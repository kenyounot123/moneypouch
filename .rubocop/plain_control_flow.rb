module RuboCop
  module Cop
    module MoneyPouch
      class PlainControlFlow < Base
        MSG = "Use if/else or an early return (`return if x`, `raise Error if x.nil?`) instead of `%<operator>s %<jump>s`."
        JUMPS = %i[ return next break ].freeze
        RAISES = %i[ raise fail throw ].freeze

        def on_or(node)
          check(node)
        end

        def on_and(node)
          check(node)
        end

        private
          def check(node)
            jump = unwrapped(node.rhs)

            if jump.type?(*JUMPS) || raises?(jump)
              add_offense(node, message: format(MSG, operator: node.operator, jump: jump.source[/\A\w+/]))
            end
          end

          def raises?(node)
            node.send_type? && node.receiver.nil? && RAISES.include?(node.method_name)
          end

          def unwrapped(node)
            node.begin_type? && node.children.one? ? unwrapped(node.children.first) : node
          end
      end
    end
  end
end
