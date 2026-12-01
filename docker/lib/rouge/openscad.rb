require 'rouge'

module Rouge
  module Lexers
    class OpenSCAD < RegexLexer
      title 'OpenSCAD'
      tag 'openscad'
      aliases 'scad'
      filenames '*.scad'
      mimetypes 'application/x-openscad'

      BRACKET_COLORS = %w[#8250df #0550ae #116329 #953800 #a626a4 #9a3412].freeze
      BRACKET_TOKENS = BRACKET_COLORS.each_index.map do |index|
        Token['Punctuation'].make_token(:"OpenSCADDepth#{index}", "scad-depth-#{index}")
      end.freeze
      LOCAL_CALL = Token['Name.Function'].make_token(:OpenSCADLocal, 'scad-call-local')
      OTHER_CALL = Token['Name.Function'].make_token(:OpenSCADOther, 'scad-call-other')

      KEYWORDS = %w[module function if else for intersection_for let each assert echo include use].freeze
      BUILTINS = %w[
        cube sphere cylinder polyhedron square circle polygon text
        translate rotate scale resize mirror multmatrix color offset hull minkowski
        union difference intersection linear_extrude rotate_extrude projection
        render children child import surface
        abs sign sin cos tan acos asin atan atan2 floor round ceil ln log pow
        sqrt exp rands min max norm cross lookup str chr ord search version
        version_num len concat is_undef is_bool is_num is_string is_list is_function
        parent_module dxf_dim dxf_cross textmetrics fontmetrics
      ].freeze

      start do
        @brackets = []
      end

      def stream_tokens(source)
        tokens = []
        super(source) { |type, value| tokens << [type, value] }
        definitions = tokens.select { |type, _| type == Name::Function }.map(&:last)
        tokens.each do |type, value|
          type = LOCAL_CALL if type == OTHER_CALL && definitions.include?(value)
          yield type, value
        end
      end

      state :root do
        rule %r/\s+/, Text::Whitespace
        rule %r{//[^\n]*}, Comment::Single
        rule %r{/\*}, Comment::Multiline, :comment
        rule %r/"/, Str::Double, :string
        rule %r/\b(include|use)(\s*)(<[^>\n]*>)/ do
          groups Keyword, Text::Whitespace, Str::Other
        end
        rule %r/\b(module|function)(\s+)([a-zA-Z_]\w*)/ do
          groups Keyword, Text::Whitespace, Name::Function
        end
        rule %r/^\s*%{1,2}[a-zA-Z_]\w*/, Name::Decorator
        rule %r/\$[a-zA-Z_]\w*/, Name::Variable::Global
        rule %r/(?:\d+\.\d*|\.\d+|\d+)(?:[eE][+-]?\d+)?/, Num
        rule %r/[a-zA-Z_]\w*/ do |match|
          word = match[0]
          if %w[true false undef].include?(word)
            token Keyword::Constant
          elsif KEYWORDS.include?(word)
            token Keyword
          elsif BUILTINS.include?(word)
            token Name::Builtin
          elsif @current_stream.check(/\s*\(/)
            token OTHER_CALL, word
          else
            token Name, word
          end
        end
        rule %r/[+\-*\/%=!<>?:&|^~#]+/, Operator
        rule %r/[{\[]/ do |match|
          token BRACKET_TOKENS[@brackets.length % BRACKET_TOKENS.length]
          @brackets << match[0]
        end
        rule %r/[}\]]/ do |match|
          expected = match[0] == '}' ? '{' : '['
          if @brackets.last == expected
            @brackets.pop
            token BRACKET_TOKENS[@brackets.length % BRACKET_TOKENS.length]
          else
            token Error
          end
        end
        rule %r/[();,.]/, Punctuation
      end

      state :comment do
        rule %r{\*/}, Comment::Multiline, :pop!
        rule %r{[^*]+|\*(?!/)}, Comment::Multiline
      end

      state :string do
        rule %r/\\./, Str::Escape
        rule %r/"/, Str::Double, :pop!
        rule %r/[^"\\]+/, Str::Double
      end
    end
  end

  module Themes
    class OpenSCAD < Github
      name 'openscad'

      style Lexers::OpenSCAD::LOCAL_CALL, fg: '#8250df', bold: true
      style Lexers::OpenSCAD::OTHER_CALL, fg: '#953800', italic: true
      style Token['Name.Builtin'], fg: '#0550ae'

      Lexers::OpenSCAD::BRACKET_TOKENS.zip(Lexers::OpenSCAD::BRACKET_COLORS).each do |token, color|
        style token, fg: color, bold: true
      end
    end
  end
end
