# frozen_string_literal: true

module BoxSystem
  # Renders an IR tree into CSS + semantic HTML.
  # Uses a grid-area shell model: containers with edge-attached children
  # (top/bottom/left/right) are split into named grid tracks, with the
  # remaining children flowing in the center track.
  class Generator
    def initialize(root)
      @root = root
      @css_blocks = []
      @warnings = []
    end

    def render
      walk(@root)
      { html: gen_html(@root), css: @css_blocks.join("\n\n"), warnings: @warnings }
    end

    private

    def walk(node)
      @css_blocks << gen_node_css(node)
      node.constraints.each do |c|
        kind = c[:kind] || c['kind']
        violation = c[:violation] || c['violation']
        @warnings << "'#{node.id}' must never overflow" if kind == 'never' && violation == 'overflow'
      end
      node.children.each { |c| walk(c) }
    end

    def classify(node)
      top = []; bottom = []; left = []; right = []; center = []
      node.children.each do |c|
        edge = c.layout.edge.to_s
        if c.layout.placement == 'attach' && edge.include?('top')
          top << c
        elsif c.layout.placement == 'attach' && edge.include?('bottom')
          bottom << c
        elsif c.layout.placement == 'attach' && edge.include?('left')
          left << c
        elsif c.layout.placement == 'attach' && edge.include?('right')
          right << c
        else
          center << c
        end
      end
      ClassifiedNode.new(shell: (top + bottom + left + right).any?, top: top, bottom: bottom,
                         left: left, right: right, center: center)
    end

    def gen_node_css(node)
      lines = []
      lines << ".#{node.id}{"
      w = sizing_to_css(node.sizing[:width])
      h = sizing_to_css(node.sizing[:height])
      lines << "width:#{w};" unless w == 'auto'
      lines << "height:#{h};" unless h == 'auto'

      p = node.spacing[:padding]
      lines << "padding:#{px(p.top)} #{px(p.right)} #{px(p.bottom)} #{px(p.left)};" if [p.top, p.right, p.bottom, p.left].any? { |v| v.to_i != 0 }
      m = node.spacing[:margin]
      lines << "margin:#{px(m.top)} #{px(m.right)} #{px(m.bottom)} #{px(m.left)};" if [m.top, m.right, m.bottom, m.left].any? { |v| v.to_i != 0 }
      lines << "background:#{node.fill};" if node.fill
      lines << "border-radius:#{px(node.radius)};" if node.radius.to_i > 0

      # Placement in the parent grid is declared on the node itself.
      case node.layout.placement
      when 'attach' then lines << "grid-area:#{node.id};"
      when 'align'
        map = { 'center' => 'center', 'top' => 'start', 'bottom' => 'end',
                'left' => 'start', 'right' => 'end', 'top-left' => 'start',
                'bottom-left' => 'start', 'top-right' => 'end', 'bottom-right' => 'end' }
        lines << "place:#{map[node.layout.align] || 'center'};"
      end

      if node.children.any?
        cl = classify(node)
        lines << 'display:grid;box-sizing:border-box;'
        if cl.shell
          render_shell(node, cl, lines)
        else
          render_flow(node, cl, lines)
        end
      else
        lines << 'box-sizing:border-box;'
      end
      lines << '}'
      lines.join
    end

    def render_shell(node, cl, lines)
      top_a = cl.top.map(&:id).join(' ')
      bot_a = cl.bottom.map(&:id).join(' ')
      lft_a = cl.left.map(&:id).join(' ')
      rgt_a = cl.right.map(&:id).join(' ')

      rows = []
      rows << %("#{top_a}") unless top_a.empty?
      rows << %("#{[lft_a, 'center', rgt_a].reject(&:empty?).join(' ')}")
      rows << %("#{bot_a}") unless bot_a.empty?

      cols = []
      cols << width_of(cl.left.first) unless cl.left.empty?
      cols << '1fr'
      cols << width_of(cl.right.first) unless cl.right.empty?

      lines << "grid-template-rows:#{top_a.empty? ? '' : 'auto '}1fr#{bot_a.empty? ? '' : ' auto'};"
      lines << "grid-template-columns:#{cols.join(' ')};"
      lines << "grid-template-areas:#{rows.join(' ')};"

      # The .center wrapper is synthetic (not a real node), so its rule lives here.
      gap_decl = node.layout.gap.to_i > 0 ? "gap:#{px(node.layout.gap)};" : ''
      center_rules = [".center{grid-area:center;#{gap_decl}}"]

      if cl.center.length > 1
        fd = node.layout.direction || 'row'
        tracks = if fd == 'row'
                   cl.center.map { |c| sizing_to_css(c.sizing[:width]) }.join(' ')
                 else
                   cl.center.map { |c| sizing_to_css(c.sizing[:height]) }.join(' ')
                 end
        tp = fd == 'row' ? 'grid-auto-columns' : 'grid-auto-rows'
        center_rules << ".center{display:grid;grid-auto-flow:#{fd};#{tp}:#{tracks};}"
      end
      @css_blocks.concat(center_rules)
    end

    def render_flow(node, cl, lines)
      fd = node.layout.direction
      if fd
        lines << "grid-auto-flow:#{fd};"
        tp = fd == 'row' ? 'grid-auto-columns' : 'grid-auto-rows'
        tracks = node.children.map { |c| sizing_to_css(fd == 'row' ? c.sizing[:width] : c.sizing[:height]) }
        lines << "#{tp}:#{tracks.join(' ')};"
      end
      lines << "gap:#{px(node.layout.gap)};" if node.layout.gap.to_i > 0
    end

    def gen_html(node, depth = 0)
      indent = '  ' * (depth + 1)
      if node.children.empty?
        return %{#{indent}<div class="#{node.id}" data-box-id="#{node.id}"></div>}
      end
      cl = classify(node)
      edge = cl.top + cl.bottom + cl.left + cl.right
      lines = [%{#{indent}<div class="#{node.id}" data-box-id="#{node.id}">}]
      edge.each { |c| lines << gen_html(c, depth + 1) }
      if cl.center.length == 1
        lines << gen_html(cl.center.first, depth + 1)
      elsif cl.center.length > 1
        lines << "#{indent}  <div class=\"center\">"
        cl.center.each { |c| lines << gen_html(c, depth + 2) }
        lines << "#{indent}  </div>"
      end
      lines << "#{indent}</div>"
      lines.join("\n")
    end

    def width_of(child)
      return 'auto' unless child
      sizing_to_css(child.sizing[:width])
    end

    def sizing_to_css(s)
      return 'auto' if s.kind == 'fluid' && s.mode == 'auto'
      return 'auto' if s.kind == 'fluid' && s.value.nil?
      return "#{fmt(s.value)}#{s.mode}" if s.kind == 'fluid'
      "#{fmt(s.value)}#{s.unit}"
    end

    # Render a number without a trailing ".0" when it is whole.
    def fmt(v)
      v == v.to_i ? v.to_i.to_s : v.to_s
    end

    def px(v)
      "#{fmt(v)}px"
    end
  end
end
