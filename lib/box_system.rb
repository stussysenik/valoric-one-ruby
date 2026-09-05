# frozen_string_literal: true

# Box System — a declarative relational layout compiler.
# Write box.md relationships; get HTML + CSS.
#
#   result = BoxSystem.compile(source)
#   result[:html]  # => semantic HTML
#   result[:css]   # => grid-based CSS
#
# Pipeline: tokenize -> parse -> IR -> render.
# Pure Ruby, zero dependencies.

require_relative 'box_system/errors'
require_relative 'box_system/ast'
require_relative 'box_system/tokenizer'
require_relative 'box_system/parser'
require_relative 'box_system/ir_builder'
require_relative 'box_system/generator'
require_relative 'box_system/compiler'

module BoxSystem
  # Compile box.md source. Returns a result hash.
  #   { ok:, error:, html:, css:, ir:, warnings:, doc: }
  def self.compile(source)
    Compiler.new.compile(source)
  end
end
