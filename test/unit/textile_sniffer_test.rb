# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class TextileSnifferTest < ActiveSupport::TestCase
  def test_detects_strong_textile_signals
    [
      'h1. Heading',
      'bq. Quote',
      'See "Redmine":https://www.redmine.org/',
      'See "Wiki":/projects/foo/wiki',
      '!image.png!',
      '|_. Header |_. Header |',
      '%{color:red}red%',
      'fn1. Footnote',
      '<notextile>*raw*</notextile>'
    ].each do |text|
      assert textile?(text), "expected Textile: #{text.inspect}"
    end
  end

  def test_detects_textile_images
    [
      '!clipboard-202611051227-f1mga.png!',
      '!{width:600px}clipboard-202609251935-ydaho.png!',
      '!>logo.JPG!',
      '!https://www.redmine.org/attachments/download/1/logo.png!',
      "Before\n!image.png!\nAfter"
    ].each do |text|
      assert textile?(text), "expected Textile: #{text.inspect}"
    end
  end

  def test_exclamation_marks_are_not_images
    [
      'Thanks!See you!',
      'ありがとうございます!よろしくお願いします!',
      'if a != b and c != d',
      '**Note** a != 0 here!',
      "![alt](image.png)\n!Note!"
    ].each do |text|
      assert_not textile?(text), "expected Markdown: #{text.inspect}"
    end
  end

  def test_detects_textile_numbered_list
    assert textile?("Steps\n# Open the page\n# Save")
    assert_not textile?("# Heading\n\nText")
    assert_not textile?("# Heading\n\n## Section")
  end

  def test_requires_two_weak_textile_signals
    assert textile?('*bold* and _em_')
    assert_not textile?('*bold* only')
  end

  def test_textile_inline_code_is_a_weak_signal
    assert textile?("*Result*\n* @OT_PGFHSFJ@ is used")
    assert_not textile?('See @OT_PGFHSFJ@ only')
    assert_not textile?('Mail user@example.com or ask @yamada and @suzuki')
    assert_not textile?('Write @*bold* and _em_@ like this'), 'markup inside @code@ is not scanned'
  end

  def test_treats_markdown_as_markdown
    [
      '# Heading',
      '**bold** and _em_',
      '[Redmine](https://www.redmine.org/)',
      '![alt](image.png)',
      "| a | b |\n|---|---|\n| 1 | 2 |",
      '~~strike~~ and *em*'
    ].each do |text|
      assert_not textile?(text), "expected Markdown: #{text.inspect}"
    end
  end

  def test_ignores_markup_inside_code
    assert_not textile?("```\nh1. not a heading\n```")
    assert_not textile?('Use `h1. Title` for headings')
    assert_not textile?("<pre>\nh1. not a heading\n</pre>")
    assert_not textile?("```\n# step 1\n# step 2\n```")
  end

  def test_ignores_syntax_common_to_both_formats
    assert_not textile?('See #123, r456 and {{toc}}')
  end

  def test_handles_nil_and_empty_text
    assert_not textile?(nil)
    assert_not textile?('')
  end

  def test_format_for
    assert_equal 'textile', TextileTransparent::TextileSniffer.format_for('h1. Heading')
    assert_equal 'common_mark', TextileTransparent::TextileSniffer.format_for('# Heading')
  end

  private

  def textile?(text)
    TextileTransparent::TextileSniffer.textile?(text)
  end
end
