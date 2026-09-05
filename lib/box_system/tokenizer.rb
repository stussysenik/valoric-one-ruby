# frozen_string_literal: true

module BoxSystem
  # Tokenizer for the box.md layout language.
  # Converts raw source into a flat token stream the parser consumes.
  Token = Struct.new(:type, :value, :line, keyword_init: true)

  class Tokenizer
    KEYWORDS = %w[
      box size padding margin radius fill role
      gap wrap where at never fits right down left up h v
      center top bottom container leaf text image overlay
      overlap overflow clip auto
    ].to_set.freeze

    def initialize(source)
      @source = source
      @i = 0
      @line = 1
    end

    def tokenize
      tokens = []
      while @i < @source.length
        ch = @source[@i]
        case ch
        when ' ', "\t", "\r", ';' then @i += 1
        when "\n" then @i += 1; @line += 1
        when '/' then skip_comment; next
        when ':' then emit(tokens, :colon, ':')
        when ',' then emit(tokens, :comma, ',')
        when '(' then emit(tokens, :lparen, '(')
        when ')' then emit(tokens, :rparen, ')')
        when '{' then emit(tokens, :lbrace, '{')
        when '}' then emit(tokens, :rbrace, '}')
        when '@' then emit(tokens, :at, '@')
        when '#' then tokens << read_hexcolor
        when '-', '>', '=' then tokens << read_operator
        when '.', /[0-9]/ then tokens << read_number
        when /[a-zA-Z_]/ then tokens << read_ident
        else raise ParseError.new("unexpected character '#{ch}'", @line)
        end
      end
      tokens << Token.new(type: :eof, value: '', line: @line)
      tokens
    end

    private

    def emit(tokens, type, value)
      tokens << Token.new(type: type, value: value, line: @line)
      @i += 1
    end

    def skip_comment
      if @source[@i + 1] == '/'
        @i += 2
        while @i < @source.length && @source[@i] != "\n"
          @i += 1
        end
      elsif @source[@i + 1] == '*'
        @i += 2
        while @i < @source.length
          if @source[@i] == '*' && @source[@i + 1] == '/'
            @i += 2
            break
          end
          @line += 1 if @source[@i] == "\n"
          @i += 1
        end
      else
        raise ParseError.new("unexpected character '/'", @line)
      end
    end

    def read_operator
      two = @source[@i, 2]
      case two
      when '->' then @i += 2; Token.new(type: :arrow, value: '->', line: @line)
      when '>>' then @i += 2; Token.new(type: :align, value: '>>', line: @line)
      when '=>' then @i += 2; Token.new(type: :attach, value: '=>', line: @line)
      else raise ParseError.new("unexpected character '#{@source[@i]}'", @line)
      end
    end

    def read_hexcolor
      start = @i
      @i += 1 # consume '#'
      while @i < @source.length && /[0-9a-fA-F]/.match?(@source[@i])
        @i += 1
      end
      Token.new(type: :number, value: @source[start...@i], line: @line)
    end

    def read_number
      start = @i
      while @i < @source.length && /[0-9.]/.match?(@source[@i])
        @i += 1
      end
      unit = ''
      while @i < @source.length && /[a-zA-Z%]/.match?(@source[@i])
        unit += @source[@i]
        @i += 1
      end
      Token.new(type: :number, value: @source[start...@i], line: @line)
    end

    def read_ident
      start = @i
      while @i < @source.length && /[a-zA-Z0-9_-]/.match?(@source[@i])
        @i += 1
      end
      word = @source[start...@i]
      lower = word.downcase
      type = KEYWORDS.include?(lower) ? :keyword : :ident
      value = lower == word ? lower : word
      Token.new(type: type, value: value, line: @line)
    end
  end
end
