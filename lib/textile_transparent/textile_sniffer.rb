# frozen_string_literal: true

# Detects whether a text was written in Textile markup.
#
# Strong signals (a single match is enough):
#   h1. headings, bq. / bc. / p. blocks, "link":url, !image.png!,
#   |_. table headers, %{style}span%, <notextile>, fn1.,
#   "# item" lines in a row (numbered list)
#
# Weak signals (ambiguous with Markdown, require >= 2 hits):
#   *bold*, _em_, -del-, +ins+, ^sup^, ~sub~, @code@
module TextileTransparent
  module TextileSniffer
    # Image file names and URLs that a Textile !image! may contain.
    IMAGE_SOURCE = '(?:https?://[^\s!]+|[^\s!]+\.(?:png|jpe?g|gif|bmp|svg|webp|tiff?))'

    STRONG_PATTERNS = [
      /^[ \t]*h[1-6]\.\s/,                             # h1. Heading
      /^[ \t]*(?:bq|bc|p)\.\s/,                        # bq. bc. p.
      %r{"[^"\n]+":(?:https?|ftp|mailto)://},          # "text":http://...
      %r{"[^"\n]+":/},                                 # "text":/local/path
      # !image.png!, !{width:600px}image.png!, !>https://...! (not ![alt](url), "a != b", "Thanks!Bye!")
      /(?<![!\w])!(?:\{[^}\n]*\}|\([^)\n]*\)|[<>=])*#{IMAGE_SOURCE}(?:\([^)\n]*\))?!(?!\w)/io,
      /^\|[_.<>=~^{\\][^|\n]*\|/,                      # |_. header | cell with attrs
      /(?<!\w)%\{[^}\n]+\}[^%\n]*%(?!\w)/,             # %{style}text%
      /^fn\d+\.\s/,                                    # fn1. footnote
      /^#+[ \t]+\S[^\n]*\n#+[ \t]+\S/                  # "# item" twice in a row (Markdown headings rarely are)
    ].freeze

    WEAK_PATTERNS = [
      /(?<!\*)\*[^\s*][^*\n]*\*(?!\*)/,                # *bold*  (not **bold**)
      /(?<!\w)_[^\s_][^_\n]*_(?!\w)/,                  # _em_
      /(?<!\w)-[^\s-][^-\n]*-(?!\w)/,                  # -deleted-
      /(?<!\w)\+[^\s+][^+\n]*\+(?!\w)/,                # +inserted+
      /(?<!\w)\^[^\s^\n]+\^(?!\w)/,                    # ^sup^
      /(?<![~\w])~[^~\s][^~\n]*~(?![~\w])/             # ~sub~ (not ~~strike~~)
    ].freeze

    # @code@ is a weak signal of its own. Its content is not scanned for the
    # other signals. Not an e-mail address or "@user" mention.
    CODE_PATTERN = /(?<![\w@])@[^@\s][^@\n]*@(?!\w)/.freeze

    # Regions that must not be scanned for markup signals.
    # <notextile> itself IS a strong textile signal, so it is handled
    # separately before stripping.
    STRIP_PATTERNS = [
      /^[ \t]*(```|~~~).*?^[ \t]*\1/m,                 # markdown fenced code
      %r{<pre[^>]*>.*?</pre>}mi,                       # textile/html <pre>
      %r{<code[^>]*>.*?</code>}mi,                     # inline code block
      /`[^`\n]+`/                                      # markdown inline code
    ].freeze

    NOTEXTILE_RE = /<notextile>/i.freeze

    class << self
      # Returns true if the text looks like it was written in Textile.
      def textile?(text)
        return false if text.nil?

        raw = text.to_s
        return true if NOTEXTILE_RE.match?(raw)

        body = strip_ignored_regions(raw.gsub(%r{<notextile>.*?</notextile>}mi, ' '))
        code = CODE_PATTERN.match?(body)
        body = body.gsub(CODE_PATTERN, ' ')

        return true if STRONG_PATTERNS.any? { |re| body =~ re }

        WEAK_PATTERNS.count { |re| body =~ re } + (code ? 1 : 0) >= 2
      end

      # Format name that should render the text under the hybrid formatter.
      def format_for(text)
        textile?(text) ? 'textile' : markdown_format
      end

      # The Markdown engine available in this Redmine version.
      def markdown_format
        if Redmine::WikiFormatting.format_names.include?('common_mark')
          'common_mark'
        else
          'markdown'
        end
      end

      private

      def strip_ignored_regions(text)
        STRIP_PATTERNS.reduce(text) { |t, re| t.gsub(re, ' ') }
      end
    end
  end
end
