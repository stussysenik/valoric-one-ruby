# frozen_string_literal: true

module BoxSystem
  # Recursive-descent parser: token stream -> BoxDocument AST.
  class Parser
    def initialize(tokens)
      @tokens = tokens
      @pos = 0
    end

    def parse
      objects = []
      morphisms = []
      constraints = []
      breakpoints = []

      until peek[:type] == :eof
        tok = peek
        case tok[:type]
        when :keyword
          case tok[:value]
          when 'box' then objects << parse_box
          when 'where' then constraints << parse_constraint
          when 'at' then breakpoints << parse_breakpoint
          else
            # A keyword like `image` or `text` can be a box id used as a
            # relation subject (e.g. `image -> down body`).
            morphisms << parse_relation
          end
        when :ident then morphisms << parse_relation
        else raise ParseError.new("unexpected token '#{tok[:value]}'", tok[:line])
        end
      end

      BoxDocument.new(objects: objects, morphisms: morphisms,
                      constraints: constraints, breakpoints: breakpoints)
    end

    private

    def peek
      @tokens[@pos]
    end

    def advance
      tok = @tokens[@pos]
      @pos += 1
      tok
    end

    def expect(type)
      tok = peek
      raise ParseError.new("expected #{type}, got '#{tok[:value]}'", tok[:line]) unless tok[:type] == type
      advance
    end

    def keyword?(kw)
      peek[:type] == :keyword && peek[:value] == kw
    end

    def parse_box
      expect_keyword('box')
      id = expect_id
      read_box_body(id)
    end

    def read_box_body(id)
      width = Length.auto
      height = Length.auto
      padding = zero_spacing
      margin = zero_spacing
      role = 'container'
      fill = nil
      radius = 0

      if peek[:type] == :lbrace
        advance # consume '{'
        until peek[:type] == :rbrace
          prop = expect(:keyword)[:value]
          expect(:colon)
          case prop
          when 'size'
            w, h = parse_size
            width = w; height = h
          when 'padding' then padding = parse_spacing
          when 'margin' then margin = parse_spacing
          when 'role' then role = expect(:keyword)[:value]
          when 'fill' then fill = parse_value
          when 'radius' then radius = expect(:number)[:value].to_f
          else raise ParseError.new("unknown property '#{prop}'", peek[:line])
          end
        end
        expect(:rbrace)
      end
      BoxObject.new(id: id, width: width, height: height, padding: padding,
                    margin: margin, role: role, fill: fill, radius: radius)
    end

    def parse_size
      w = parse_length
      advance if peek[:type] == :ident && peek[:value] == 'x'
      h = parse_length
      [w, h]
    end

    def parse_length
      if keyword?('auto')
        advance
        return Length.auto
      end
      advance
      tok = @tokens[@pos - 1]
      m = tok[:value].match(/\A([\d.]+)(.*)\z/)
      raise ParseError.new("invalid length '#{tok[:value]}'", tok[:line]) unless m
      Length.new(kind: (m[2].empty? ? 'px' : m[2]), value: m[1].to_f)
    end

    def parse_value
      if peek[:type] == :number
        advance[:value]
      else
        advance[:value]
      end
    end

    def parse_spacing
      first = expect(:number)[:value].to_f
      unless peek[:type] == :number
        return Spacing.new(kind: 'all', value: first, vertical: 0, horizontal: 0,
                           top: first, right: first, bottom: first, left: first)
      end
      second = advance[:value].to_f
      unless peek[:type] == :number
        return Spacing.new(kind: 'axis', value: 0, vertical: first, horizontal: second,
                           top: first, right: second, bottom: first, left: second)
      end
      third = advance[:value].to_f
      fourth = advance[:value].to_f
      Spacing.new(kind: 'sides', value: 0, vertical: 0, horizontal: 0,
                  top: first, right: second, bottom: third, left: fourth)
    end

    def parse_relation
      subject = expect_id
      tok = peek

      if tok[:type] == :arrow
        advance
        dir = expect(:keyword)[:value]
        obj = expect_id
        gap = 0
        wrap = false
        if keyword?('gap')
          advance
          expect(:colon)
          gap = expect(:number)[:value].to_f
        end
        if keyword?('wrap')
          advance
          wrap = true
        end
        morph = Morphism.new(type: 'flow', direction: dir, gap: gap, wrap: wrap,
                             target: nil, edge: nil)
        return Relation.new(subject: subject, morphism: morph, object: obj)
      end

      if tok[:type] == :align
        advance
        target = expect(:keyword)[:value]
        obj = expect_id
        morph = Morphism.new(type: 'align', target: target, gap: 0, wrap: false,
                             direction: nil, edge: nil)
        return Relation.new(subject: subject, morphism: morph, object: obj)
      end

      if tok[:type] == :attach
        advance
        edge = expect(:keyword)[:value]
        if edge == 'fill' && peek[:type] == :keyword && %w[top bottom left right].include?(peek[:value])
          edge = "#{edge}-#{advance[:value]}"
        end
        obj = '__parent__'
        # Explicit target only when edge is compound-free and followed by an ident.
        unless edge.include?('-') || peek[:type] != :ident
          obj = advance[:value]
        end
        morph = Morphism.new(type: 'attach', edge: edge, gap: 0, wrap: false,
                             direction: nil, target: nil)
        return Relation.new(subject: subject, morphism: morph, object: obj)
      end

      raise ParseError.new("expected relation operator (-> , >> , =>)", tok[:line])
    end

    def parse_constraint
      expect_keyword('where')
      box_id = expect_id
      Constraint.new(box_id: box_id, predicate: parse_predicate)
    end

    def parse_predicate
      if keyword?('never')
        advance
        { kind: 'never', violation: expect(:keyword)[:value] }
      elsif keyword?('fits')
        advance
        { kind: 'fits', container_id: expect_id }
      else
        min = expect(:number)[:value].to_f
        expect(:comma)
        max = expect(:number)[:value].to_f
        { kind: 'range', min: min, max: max }
      end
    end

    def parse_breakpoint
      expect_keyword('at')
      name = expect_id
      expect(:lparen)
      width = expect(:number)[:value].to_f
      expect(:rparen)
      expect(:lbrace)
      morphisms = []
      until peek[:type] == :rbrace
        morphisms << parse_relation
      end
      expect(:rbrace)
      Breakpoint.new(name: name, width: width, morphisms: morphisms)
    end

    def expect_keyword(kw)
      raise ParseError.new("expected '#{kw}', got '#{peek[:value]}'", peek[:line]) unless keyword?(kw)
      advance
    end

    def expect_id
      tok = peek
      raise ParseError.new("expected identifier, got '#{tok[:value]}'", tok[:line]) unless %i[ident keyword].include?(tok[:type])
      advance[:value]
    end

    def zero_spacing
      Spacing.new(kind: 'all', value: 0, vertical: 0, horizontal: 0,
                  top: 0, right: 0, bottom: 0, left: 0)
    end
  end
end
