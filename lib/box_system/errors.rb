# frozen_string_literal: true

module BoxSystem
  class ParseError < StandardError
    attr_reader :line

    def initialize(message, line = nil)
      @line = line
      super(line ? "Line #{line}: #{message}" : message)
    end
  end

  class CompileError < StandardError; end
end
