;; queries/markdown_inline/highlights.scm without conceals, so table cells keep their width;
;; regenerate after editing that file
; From MDeiml/tree-sitter-markdown
(code_span) @markup.raw @nospell

(emphasis) @markup.italic

(strong_emphasis) @markup.strong

(strikethrough) @markup.strikethrough

(shortcut_link
  (link_text) @nospell)

[
  (backslash_escape)
  (hard_line_break)
] @string.escape

; codeblock and text style markers
([
  (code_span_delimiter)
  (emphasis_delimiter)
] @punctuation.delimiter)

; inline link brackets
(inline_link
  [
    "["
    "]"
  ] @markup.link)

(inline_link
  [
    "("
    ")"
  ] @markup.link.url)

[
  (link_label)
  (link_text)
  (link_title)
  (image_description)
] @markup.link.label

((inline_link
  (link_destination) @_url) @_label
  (#set! @_label url @_url))

((image
  (link_destination) @_url) @_label
  (#set! @_label url @_url))

; image markers
(image
  [
    "!"
    "["
    "]"
  ] @markup.link)

(image
  [
    "("
    ")"
  ] @markup.link.url)

; full reference links
(full_reference_link
  [
    "["
    "]"
    (link_label)
  ] @markup.link)

; collapsed reference links
(collapsed_reference_link
  [
    "["
    "]"
  ] @markup.link)

; shortcut links
(shortcut_link
  [
    "["
    "]"
  ] @markup.link)

[
  (link_destination)
  (uri_autolink)
  (email_autolink)
] @markup.link.url @nospell

((uri_autolink) @_url
  (#offset! @_url 0 1 0 -1)
  (#set! @_url url @_url))

(entity_reference) @nospell

; HTML entities
((entity_reference) @character.special
  (#eq? @character.special "&nbsp;"))

((entity_reference) @character.special
  (#eq? @character.special "&lt;"))

((entity_reference) @character.special
  (#eq? @character.special "&gt;"))

((entity_reference) @character.special
  (#eq? @character.special "&amp;"))

((entity_reference) @character.special
  (#eq? @character.special "&quot;"))

((entity_reference) @character.special
  (#any-of? @character.special "&ensp;" "&emsp;"))
