# frozen_string_literal: true

require 'minitest/autorun'
require_relative '../lib/box_system'

module BoxSystem
  class CompilerTest < Minitest::Test
    # -- Example 1: App Shell ------------------------------------
    def test_app_shell_compiles
      src = <<~BOX
        box root { size: 100vw x 100vh; role: container }
        box header { size: auto x 64px; padding: 0 24px; fill: #1e293b; radius: 8 }
        box sidebar { size: 280px x auto; padding: 16px; fill: #0f172a; radius: 8 }
        box main { size: 1fr x auto; padding: 24px; fill: #1e293b; radius: 8 }
        box card { size: auto x auto; padding: 16px; fill: #334155; radius: 8 }

        root -> down header
        header => fill top
        root -> down sidebar
        sidebar => fill left
        sidebar -> right main gap: 16px
        main -> down card gap: 12px

        where card never overflow
      BOX
      result = BoxSystem.compile(src)
      assert result[:ok], "expected ok, got error: #{result[:error]}"
      assert_includes result[:html], 'data-box-id="root"'
      assert_includes result[:html], 'data-box-id="sidebar"'
      assert_includes result[:css], 'display:grid'
      assert_includes result[:css], 'grid-template-areas'
    end

    # -- Example 2: Dashboard ------------------------------------
    def test_dashboard_compiles
      src = <<~BOX
        box root { size: 100vw x 100vh; role: container }
        box navbar { size: auto x 56px; padding: 0 24px; fill: #1e293b; radius: 8 }
        box content { size: auto x 1fr; padding: 24px; fill: #0f172a; radius: 8 }
        box card { size: 1fr x 180px; padding: 20px; fill: #1e293b; radius: 10 }
        box metric { size: auto x auto; fill: #38bdf8 }
        box label { size: auto x auto; fill: #94a3b8 }

        root -> down navbar
        navbar => fill top
        root -> down content
        content -> right card gap: 20px wrap
        card -> down metric
        metric -> down label gap: 4px

        where card never overlap
      BOX
      result = BoxSystem.compile(src)
      assert result[:ok], result[:error]
      assert_includes result[:css], 'grid-auto-flow:row'
    end

    # -- Example 3: Card Grid ------------------------------------
    def test_card_grid_compiles
      src = <<~BOX
        box root { size: 100vw x auto; padding: 32px; fill: #0f172a; radius: 12 }
        box card { size: 300px x 380px; padding: 16px; fill: #1e293b; radius: 12 }
        box image { size: auto x 180px; fill: #334155; radius: 8 }
        box body { size: auto x auto; padding: 12px 0 }
        box title { size: auto x auto; fill: #f1f5f9 }
        box desc { size: auto x auto; fill: #94a3b8 }
        box actions { size: auto x 44px }
        box button { size: 120px x 40px; fill: #38bdf8; radius: 8 }

        root -> right card gap: 24px wrap
        card -> down image
        image -> down body
        body -> down title
        title -> down desc gap: 8px
        desc -> down actions
        actions -> right button

        where card never overlap
      BOX
      result = BoxSystem.compile(src)
      assert result[:ok], result[:error]
      assert_includes result[:css], 'grid-auto-columns:300px'
    end

    # -- Example 4: Auth Screen (align) --------------------------
    def test_auth_screen_compiles
      src = <<~BOX
        box root { size: 100vw x 100vh; role: container; fill: #0f172a }
        box card { size: 420px x auto; padding: 48px; fill: #1e293b; radius: 16 }
        box brand { size: auto x auto; fill: #f8fafc }
        box title { size: auto x auto; fill: #f1f5f9 }
        box subtitle { size: auto x auto; fill: #94a3b8 }
        box form { size: auto x auto }
        box field { size: auto x 64px; padding: 8px 0 }
        box label { size: auto x auto; fill: #cbd5e1 }
        box input { size: auto x 48px; fill: #0f172a; radius: 6 }
        box submit { size: auto x 52px; fill: #38bdf8; radius: 8 }

        card >> center root
        card -> down brand
        brand -> down title gap: 4px
        title -> down subtitle gap: 24px
        subtitle -> down form
        form -> down field
        field -> down label
        label -> down input gap: 8px
        input -> down submit gap: 24px

        where card fits root
      BOX
      result = BoxSystem.compile(src)
      assert result[:ok], result[:error]
      assert_includes result[:css], 'place:center'
    end

    # -- Example 5: Settings (two-column form) -------------------
    def test_settings_compiles
      src = <<~BOX
        box root { size: 100vw x 100vh; padding: 32px; fill: #0f172a; radius: 12 }
        box nav { size: 220px x auto; padding: 8px; fill: #1e293b; radius: 10 }
        box main { size: 1fr x auto; padding: 0 32px }
        box section { size: auto x auto }
        box heading { size: auto x auto; fill: #f1f5f9 }
        box field { size: auto x 72px; padding: 12px 0 }
        box label { size: 180px x auto; fill: #cbd5e1 }
        box input { size: 1fr x 44px; fill: #1e293b; radius: 6 }
        box actions { size: auto x 48px; padding: 24px 0 }
        box save { size: 120px x 44px; fill: #38bdf8; radius: 8 }
        box cancel { size: 100px x 44px; fill: #475569; radius: 8 }

        root -> right nav gap: 0
        nav -> right main
        main -> down section
        section -> down heading
        heading -> down field gap: 8px
        field -> right label
        label -> right input gap: 16px
        field -> down actions
        actions -> right save gap: 12px
        save -> right cancel
      BOX
      result = BoxSystem.compile(src)
      assert result[:ok], result[:error]
      # label is a fixed-width (180px) two-column field; input flexes (1fr).
      assert_includes result[:css], 'width:180px'
      assert_includes result[:css], '.input{width:1fr'
    end

    # -- Error handling ------------------------------------------
    def test_syntax_error_reported
      src = 'box root { size: 100vw x 100vh } root ->'
      result = BoxSystem.compile(src)
      refute result[:ok]
      assert result[:error]
    end

    def test_doc_comment_ignored
      src = <<~BOX
        // a comment
        box root { size: 100vw x 100vh }
      BOX
      result = BoxSystem.compile(src)
      assert result[:ok], result[:error]
    end

    # -- Constraints produce warnings ----------------------------
    def test_overflow_constraint_warns
      src = <<~BOX
        box root { size: 100vw x 100vh }
        box card { size: 50px x 50px }
        root -> right card
        where card never overflow
      BOX
      result = BoxSystem.compile(src)
      assert result[:ok], result[:error]
      assert result[:warnings].any? { |w| w.include?('overflow') }
    end

    # -- Output validity -----------------------------------------
    def test_html_has_data_box_ids
      src = <<~BOX
        box root { size: 100vw x 100vh }
        box a { size: 50px x 50px }
        box b { size: 50px x 50px }
        root -> right a
        a -> right b
      BOX
      result = BoxSystem.compile(src)
      assert result[:ok], result[:error]
      assert_includes result[:html], 'data-box-id="root"'
      assert_includes result[:html], 'data-box-id="a"'
      assert_includes result[:html], 'data-box-id="b"'
    end

    def test_ir_tree_has_children
      src = <<~BOX
        box root { size: 100vw x 100vh }
        box a { size: 50px x 50px }
        root -> right a
      BOX
      result = BoxSystem.compile(src)
      root = result[:ir][:root]
      assert_equal 'root', root.id
      assert_equal 1, root.children.length
      assert_equal 'a', root.children.first.id
    end
  end
end
