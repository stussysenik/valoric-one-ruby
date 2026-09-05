# frozen_string_literal: true

module BoxSystem
  # Builds the IR layout tree from a parsed BoxDocument.
  # Ports the showcase compiler's grid-area shell model: each container is
  # decomposed into top/bottom/left/right/center tracks so edge-attached
  # children and flow children coexist in one grid.
  class IrBuilder
    def build(doc)
      children_map = Hash.new { |h, k| h[k] = [] }
      layouts = {}
      child_ids = Set.new
      flow_parent = {}

      doc.morphisms.each do |rel|
        m = rel.morphism
        case m.type
        when 'flow'
          add_child(children_map, rel.subject, rel.object)
          child_ids << rel.object
          flow_parent[rel.object] = rel.subject
          merge_layout(layouts, rel.object, NodeLayout.new(placement: 'flow'))
          dir = %w[right left].include?(m.direction) ? 'row' : 'column'
          existing = layouts[rel.subject]
          gap = [existing&.gap.to_i, m.gap.to_i].max
          # Only add direction/gap to the subject (the flow container). Do NOT
          # reset its placement — it may already be 'align' or 'attach' from a
          # prior morphism (e.g. `card >> center root` then `card -> down x`).
          merge_layout(layouts, rel.subject, NodeLayout.new(direction: dir, gap: gap))
        when 'align'
          add_child(children_map, rel.object, rel.subject)
          child_ids << rel.subject
          flow_parent[rel.subject] = rel.object
          merge_layout(layouts, rel.subject, NodeLayout.new(placement: 'align', align: m.target))
        when 'attach'
          unless flow_parent.key?(rel.subject)
            add_child(children_map, '__root__', rel.subject)
            flow_parent[rel.subject] = '__root__'
          end
          merge_layout(layouts, rel.subject, NodeLayout.new(placement: 'attach', edge: m.edge))
        end
      end

      roots = doc.objects.reject { |o| child_ids.include?(o.id) }
      built = Set.new
      root_nodes = roots.map { |o| build_node(o, doc, children_map, layouts, built) }

      constraint_map = build_constraint_map(doc.constraints)
      with_cs = root_nodes.map { |n| attach_constraints(n, constraint_map) }

      root = if with_cs.length == 1
               with_cs.first
             else
               implicit_root(with_cs)
             end
      { root: root, breakpoints: [] }
    end

    private

    def add_child(map, parent, child)
      map[parent] << child
    end

    def merge_layout(layouts, id, partial)
      existing = layouts[id] || NodeLayout.new(placement: 'root')
      merged = existing.to_h.merge(partial.to_h.compact)
      layouts[id] = NodeLayout.new(**merged)
    end

    def build_node(o, doc, children_map, layouts, built)
      return leaf_node(o, layouts[o.id] || NodeLayout.new(placement: 'root')) if built.include?(o.id)
      built << o.id

      cids = children_map[o.id] || []
      cobjs = cids.map { |id| doc.objects.find { |x| x.id == id } }.compact

      IrNode.new(
        id: o.id, role: o.role, fill: o.fill, radius: o.radius.to_i,
        sizing: { width: length_to_sized(o.width), height: length_to_sized(o.height) },
        spacing: { padding: spacing_to4(o.padding), margin: spacing_to4(o.margin) },
        layout: layouts[o.id] || NodeLayout.new(placement: 'root'),
        constraints: [],
        children: cobjs.map { |c| build_node(c, doc, children_map, layouts, built) }
      )
    end

    def leaf_node(o, layout)
      IrNode.new(id: o.id, role: o.role, fill: o.fill, radius: o.radius.to_i,
                 sizing: { width: length_to_sized(o.width), height: length_to_sized(o.height) },
                 spacing: { padding: spacing_to4(o.padding), margin: spacing_to4(o.margin) },
                 layout: layout, constraints: [], children: [])
    end

    def implicit_root(children)
      IrNode.new(id: '__root__', role: 'container', fill: nil, radius: 0,
                 sizing: { width: SizedValue.new(kind: 'fluid', mode: 'auto'),
                           height: SizedValue.new(kind: 'fluid', mode: 'auto') },
                 spacing: { padding: zero4, margin: zero4 },
                 layout: NodeLayout.new(placement: 'root'),
                 constraints: [], children: children)
    end

    def attach_constraints(node, cmap)
      IrNode.new(id: node.id, role: node.role, fill: node.fill, radius: node.radius,
                 sizing: node.sizing, spacing: node.spacing, layout: node.layout,
                 constraints: cmap[node.id] || [],
                 children: node.children.map { |c| attach_constraints(c, cmap) })
    end

    def build_constraint_map(constraints)
      map = Hash.new { |h, k| h[k] = [] }
      constraints.each { |c| map[c.box_id] << c.predicate }
      map
    end

    def length_to_sized(l)
      return SizedValue.new(kind: 'fluid', mode: 'auto') if l.kind == 'auto'
      return SizedValue.new(kind: 'fluid', mode: 'fr', value: l.value) if l.kind == 'fr'
      return SizedValue.new(kind: 'fluid', mode: l.kind, value: l.value) if %w[percent vw vh em].include?(l.kind)
      SizedValue.new(kind: 'fixed', value: l.value, unit: 'px')
    end

    def spacing_to4(s)
      case s.kind
      when 'all' then Spacing4.new(top: s.value, right: s.value, bottom: s.value, left: s.value)
      when 'axis' then Spacing4.new(top: s.vertical, right: s.horizontal, bottom: s.vertical, left: s.horizontal)
      else Spacing4.new(top: s.top, right: s.right, bottom: s.bottom, left: s.left)
      end
    end

    def zero4
      Spacing4.new(top: 0, right: 0, bottom: 0, left: 0)
    end
  end
end
