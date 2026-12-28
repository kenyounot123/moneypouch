require "test_helper"

class CommentsTest < ActiveSupport::TestCase
  GENERATED = Rails.root.join("test/lint/generated_comments.txt")
  SKIPPED = %r{\A(?:db/\w*schema\.rb|vendor/|public/|test/fixtures/files/)}
  RUBY_FILE = %r{(?:\.(?:rb|rake|ru)|\A(?:Gemfile|Rakefile))\z}
  SCRIPT = %r{\A(?:bin|script)/}
  RUBY_DIRECTIVE = /\A#(?:!| frozen_string_literal: )/
  PATTERNS = {
    /\.(?:js|mjs)\z/ => %r{^[ \t]*//.*|[ \t]//[ \t].*|/\*(?m:.*?)\*/},
    /\.css\z/ => %r{/\*.*?\*/}m,
    /\.erb\z/ => /<%-?\s*#(?!\s*(?:locals:|herb:disable )).*|<!--.*/,
    /(?:\.ya?ml|\ADockerfile)\z/ => /^[ \t]*#.*|[ \t]#[ \t].*/
  }.freeze

  test "the only comments are the ones Rails and the gem installers generate" do
    added = comments - GENERATED.readlines(chomp: true)

    assert added.empty?, <<~MESSAGE
      Delete these comments and say it with a name instead. Only when Rails or a gem installer
      generated the line does it go in #{GENERATED.relative_path_from(Rails.root)}.

      #{added.join("\n")}
    MESSAGE
  end

  private
    def comments
      project_files.reject { |path| path.match?(SKIPPED) }.flat_map do |path|
        comments_in(path).map { |comment| "#{path}: #{comment.squish}" }
      end
    end

    def project_files
      IO.popen(%w[ git ls-files -z --cached --others --exclude-standard ], chdir: Rails.root, &:read)
        .split("\0").select { |path| Rails.root.join(path).file? }
    end

    def comments_in(path)
      if ruby?(path)
        Prism.parse_file(Rails.root.join(path).to_s).comments.map(&:slice).grep_v(RUBY_DIRECTIVE)
      elsif path.match?(SCRIPT)
        source(path).scan(/^[ \t]*#(?!!).*/)
      else
        pattern = PATTERNS.find { |name, _| path.match?(name) }&.last
        pattern.nil? ? [] : source(path).scan(pattern)
      end
    end

    def ruby?(path)
      path.match?(RUBY_FILE) || (path.match?(SCRIPT) && source(path).lines.first.to_s.match?(/\A#!.*ruby/))
    end

    def source(path)
      Rails.root.join(path).read
    end
end
