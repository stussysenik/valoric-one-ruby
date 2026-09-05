# frozen_string_literal: true

module BoxSystem
  # Top-level compiler: box.md source -> { ok, html, css, ir, warnings, error }.
  # Ports the showcase compiler's pipeline: tokenize -> parse -> IR -> render.
  class Compiler
    def compile(source)
      doc = parse(source)
      ir = IrBuilder.new.build(doc)
      result = Generator.new(ir[:root]).render
      {
        ok: true, error: nil,
        html: result[:html], css: result[:css],
        ir: ir, warnings: result[:warnings], doc: doc
      }
    rescue ParseError, CompileError => e
      {
        ok: false, error: e.message,
        html: '', css: '', ir: empty_ir, warnings: [], doc: empty_doc
      }
    end

    private

    def parse(source)
      tokens = Tokenizer.new(source).tokenize
      Parser.new(tokens).parse
    end

    def empty_ir
      { root: IrNode.new(id: '__root__', role: 'container', fill: nil, radius: 0,
                         sizing: { width: SizedValue.new(kind: 'fluid', mode: 'auto'),
                                   height: SizedValue.new(kind: 'fluid', mode: 'auto') },
                         spacing: { padding: Spacing4.new(top: 0, right: 0, bottom: 0, left: 0),
                                    margin: Spacing4.new(top: 0, right: 0, bottom: 0, left: 0) },
                         layout: NodeLayout.new(placement: 'root'),
                         constraints: [], children: []),
        breakpoints: [] }
    end

    def empty_doc
      BoxDocument.new(objects: [], morphisms: [], constraints: [], breakpoints: [])
    end
  end
end
