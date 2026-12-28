require "test_helper"

class DocumentsTest < ActiveSupport::TestCase
  HOMES = %r{\A(?:(?:AGENTS|CHANGELOG|CLAUDE|README)\.md|\.claude/skills/.+)\z}
  INSTALLED = %r{\Avendor/}

  test "no plan or design doc lives in the repo" do
    strays = documents.reject { |path| path.match?(HOMES) || path.match?(INSTALLED) }

    assert strays.empty?, <<~MESSAGE
      Plans live outside the repo. Move what lasts into .claude/skills/verify-moneypouch/features/
      and delete the rest.

      #{strays.join("\n")}
    MESSAGE
  end

  private
    def documents
      IO.popen(%w[ git ls-files -z --cached --others --exclude-standard -- *.md *.mdc ], chdir: Rails.root, &:read).split("\0")
    end
end
