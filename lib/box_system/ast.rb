# frozen_string_literal: true

module BoxSystem
  # AST node structs — the parsed representation of a box.md document.
  Length = Struct.new(:kind, :value, keyword_init: true) do
    def self.auto
      new(kind: 'auto', value: 0)
    end
  end

  Spacing = Struct.new(:kind, :value, :vertical, :horizontal,
                       :top, :right, :bottom, :left, keyword_init: true)

  BoxObject = Struct.new(:id, :width, :height, :padding, :margin,
                         :role, :fill, :radius, keyword_init: true)

  Morphism = Struct.new(:type, :direction, :target, :edge, :gap, :wrap, keyword_init: true)

  Relation = Struct.new(:subject, :morphism, :object, keyword_init: true)

  Constraint = Struct.new(:box_id, :predicate, keyword_init: true)

  Breakpoint = Struct.new(:name, :width, :morphisms, keyword_init: true)

  BoxDocument = Struct.new(:objects, :morphisms, :constraints, :breakpoints, keyword_init: true)

  # IR node structs — the compiled layout tree.
  SizedValue = Struct.new(:kind, :value, :unit, :mode, keyword_init: true)
  Spacing4 = Struct.new(:top, :right, :bottom, :left, keyword_init: true)
  NodeLayout = Struct.new(:placement, :direction, :gap, :edge, :align, keyword_init: true)
  IrNode = Struct.new(:id, :role, :fill, :radius, :sizing, :spacing,
                      :layout, :constraints, :children, keyword_init: true)
  ClassifiedNode = Struct.new(:shell, :top, :bottom, :left, :right, :center, keyword_init: true)
end
