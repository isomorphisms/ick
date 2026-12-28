/* Exercise the GCC foreign protocol boundary with the maintained parser's
   output. This does not implement or substitute ICKY grammar. */
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>
#include "../../../ick/source/gcc/c/icky-protocol.h"

using namespace icky_consumer;
static unsigned assertions;
static void check (bool condition, const char *name)
{
  if (!condition) { fprintf (stderr, "FAIL\t%s\n", name); exit (1); }
  ++assertions;
  printf ("PASS\t%s\n", name);
}
static std::string read (const char *path)
{
  FILE *file = fopen (path, "rb");
  if (!file) exit (2);
  std::string bytes;
  char buffer[4096]; size_t amount;
  while ((amount = fread (buffer, 1, sizeof buffer, file))) bytes.append (buffer, amount);
  if (ferror (file) || fclose (file)) exit (2);
  return bytes;
}
static void retain (const std::string &path, const std::string &bytes)
{
  FILE *file = fopen (path.c_str (), "wb");
  if (!file || fwrite (bytes.data (), 1, bytes.size (), file) != bytes.size ()
      || fclose (file)) exit (2);
}
static std::string replace (std::string text, const std::string &from,
                            const std::string &to)
{
  size_t at = text.find (from);
  if (at == std::string::npos) exit (2);
  text.replace (at, from.size (), to);
  return text;
}
static bool consume (const std::string &source, const std::vector<lexeme> &tokens,
                     const std::string &protocol, std::string &problem, plan &meaning)
{
  problem.clear ();
  reader decoder (source, tokens, problem);
  node syntax;
  return decoder.decode (protocol, syntax) && admitted_plan (syntax, meaning, problem);
}
/* Give the reader a matching frame, token and leaf even in the negative
   cases.  Reject the identifier itself, not an unrelated span mismatch.  */
static void names (const std::string &directory)
{
  const std::string starts = "_ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
  const std::string tails = starts + "0123456789";
  bool first = true, rest = true;
  for (unsigned byte = 0; byte != 256; ++byte)
    {
      const std::string one (1, static_cast<char> (byte));
      const bool initial = starts.find (one) != std::string::npos;
      const bool subsequent = tails.find (one) != std::string::npos;
      first &= name_spelling (one) == initial && name_spelling (one + "A") == initial;
      rest &= name_spelling ("x" + one) == subsequent
              && name_spelling ("x" + one + "9") == subsequent;
    }
  check (!name_spelling (""), "empty-name");
  check (first, "all-256-initial-bytes");
  check (rest, "all-256-interior-and-final-bytes");
  const std::string original = read ((directory + "/name.tsv").c_str ());
  const std::string valid = "_aZ09";
  for (const std::string spelling : {"_aZ09", "Ab_09", "x9_Z0", "0aZ09",
                                      "12345", "$aZ09", "a_Z0$", "a-Z09"})
    {
      std::string protocol = replace (original, hex (valid), hex (spelling));
      protocol = replace (protocol, valid + "\t" + hex (valid),
                          spelling + "\t" + hex (spelling));
      std::vector<lexeme> tokens = {{lexeme_kind::name, spelling, 0, spelling.size ()}};
      std::string problem;
      plan meaning;
      bool accepted = consume (spelling, tokens, protocol, problem, meaning);
      if (spelling == valid || spelling == "Ab_09" || spelling == "x9_Z0")
        check (accepted && !meaning.assignment && meaning.value == 0,
               "valid-mixed-ASCII-name");
      else
        check (!accepted && problem == "ICKY_NAME_SPELLING", "invalid-ASCII-name");
    }
  const std::string beta = "β";
  std::string forged = read ((directory + "/epsilon.tsv").c_str ());
  forged = replace (forged, "constant\t", "name\t");
  retain (directory + "/epsilon-as-name.tsv", forged);
  forged = replace (forged, "ceb5", "ceb2");
  forged = replace (forged, "ε\tceb5", "β\tceb2");
  retain (directory + "/beta-as-name.tsv", forged);
  std::vector<lexeme> tokens = {{lexeme_kind::name, beta, 0, beta.size ()}};
  std::string problem;
  plan meaning;
  check (!consume (beta, tokens, forged, problem, meaning)
         && problem == "ICKY_NAME_SPELLING", "Unicode-C-name-outside-ICKY-domain");
}
static void constants (const std::string &directory)
{
  std::string problem;
  node syntax;
  plan meaning;
  for (std::string literal : {"ε", "∞"})
    {
      std::string path = directory + (literal == "ε" ? "/epsilon.tsv" : "/infinity.tsv");
      std::string protocol = read (path.c_str ());
      std::vector<lexeme> tokens = {{lexeme_kind::constant, literal, 0, literal.size ()}};
      reader decoder (literal, tokens, problem);
      check (decoder.decode (protocol, syntax) && syntax.children.size () == 1
             && syntax.children[0].kind == node_kind::constant
             && syntax.children[0].value == literal
             && syntax.children[0].span.character_finishing == 1
             && syntax.children[0].span.byte_finishing == literal.size (),
             literal == "ε" ? "located-epsilon" : "located-infinity");
      check (!admitted_plan (syntax, meaning, problem) && problem == "ICKY_CONSTANT_UNSUPPORTED",
             "constant-has-no-C-value");
      check (!decoder.decode (replace (protocol, "constant\t", "name\t"), syntax)
             && problem == "ICKY_CONSTANT_SPELLING", "constant-as-name");
      check (!decoder.decode (replace (protocol, "constant\t", "glyph\t"), syntax)
             && problem == "ICKY_CONSTANT_SPELLING", "constant-as-glyph");
      check (!decoder.decode (replace (protocol, "\t" + literal + "\t",
                                       literal == "ε" ? "\t∞\t" : "\tε\t"), syntax)
             && problem == "ICKY_SOURCE_SPELLING", "changed-constant-value");
      check (!decoder.decode (replace (protocol, literal + "\t" + hex (literal),
                                       literal + "\t78"), syntax)
             && problem == "ICKY_SOURCE_SPELLING", "changed-constant-bytes");
      check (!decoder.decode (replace (protocol, "constant\t0.0\t0", "constant\t0.0\t1"), syntax)
             && problem == "ICKY_SOURCE_SPAN", "changed-constant-span");
      tokens[0].kind = lexeme_kind::name;
      check (!decoder.decode (protocol, syntax) && problem == "ICKY_SOURCE_MAP",
             "constant-bound-to-C-identifier");
    }
  std::string source = "− ∞";
  std::vector<lexeme> tokens = {
    {lexeme_kind::glyph, "−", 0, 3}, {lexeme_kind::constant, "∞", 4, 7}
  };
  reader decoder (source, tokens, problem);
  check (decoder.decode (read ((directory + "/minus-infinity.tsv").c_str ()), syntax)
         && syntax.children.size () == 2 && syntax.children[0].kind == node_kind::glyph
         && syntax.children[0].value == "−" && syntax.children[1].kind == node_kind::constant
         && syntax.children[1].value == "∞", "minus-and-infinity-remain-separate");
  check (!admitted_plan (syntax, meaning, problem) && problem == "ICKY_CONSTANT_UNSUPPORTED",
         "no-signed-infinity-lowering");
  source = "x ← ( ε )";
  tokens = {{lexeme_kind::name, "x", 0, 1}, {lexeme_kind::glyph, "←", 2, 5},
            {lexeme_kind::opening, "(", 6, 7}, {lexeme_kind::constant, "ε", 8, 10},
            {lexeme_kind::closing, ")", 11, 12}};
  std::string grouped = read ((directory + "/grouped.tsv").c_str ());
  check (decoder.decode (grouped, syntax) && !admitted_plan (syntax, meaning, problem)
         && problem == "ICKY_CONSTANT_UNSUPPORTED" && !meaning.assignment,
         "grouped-constant-cannot-assign");
  check (!decoder.decode (replace (grouped, "name\t0.0", "constant\t0.0"), syntax)
         && problem == "ICKY_CONSTANT_SPELLING", "unknown-constant");
  check (!decoder.decode (grouped + "warning\tignored\n", syntax)
         && problem == "ICKY_PROTOCOL_TRAILING", "validate-rest-of-stream-before-refusing");
}
int main (int argc, char **argv)
{
  if (argc != 2) return 2;
  std::string directory = argv[1], problem;
  std::string source = read ((directory + "/assignment.icky").c_str ());
  std::string protocol = read ((directory + "/protocol.tsv").c_str ());
  check (source == "x ← ( 010 )", "canonical-fixture");
  std::vector<lexeme> tokens = {
    {lexeme_kind::name, "x", 0, 1},
    {lexeme_kind::glyph, "←", 2, 5},
    {lexeme_kind::opening, "(", 6, 7},
    {lexeme_kind::natural, "010", 8, 11},
    {lexeme_kind::closing, ")", 12, 13}
  };
  plan meaning;
  check (consume (source, tokens, protocol, problem, meaning), "maintained-parser-output");
  check (meaning.assignment && meaning.target == 0 && meaning.operation == 1
         && meaning.value == 3, "checked-AST-selects-original-CPP-operands");
  check (!consume (source, tokens, "", problem, meaning)
         && problem == "ICKY_PROTOCOL_BOUNDARY", "no-op-parser");
  check (!consume (source, tokens, protocol.substr (0, protocol.size () - 1), problem, meaning),
         "truncated-protocol");
  check (!consume (source, tokens, protocol + "warning\tignored\n", problem, meaning),
         "unexpected-record");
  check (!consume (source, tokens, replace (protocol, "7820e28690", "7920e28690"), problem, meaning)
         && problem == "ICKY_SOURCE_FRAME", "different-complete-source-frame");
  check (!consume (source, tokens, replace (protocol, "\t10\t303130", "\t8\t303130"), problem, meaning)
         && problem == "ICKY_LITERAL_VALUE", "Nat-is-not-C-octal-value");
  check (!consume (source, tokens, replace (protocol, "\t10\t303130", "\t10\t3130"), problem, meaning)
         && problem == "ICKY_SOURCE_SPELLING", "lost-leading-zero-spelling");
  check (!consume (source, tokens, replace (protocol, "natural\t0.2.0", "natural\t0.2.1"), problem, meaning),
         "reordered-AST-path");
  const std::string glyph = "glyph\t0.1\t2\t1\t3\t3\t1\t4\t2\t5\t←\te28690";
  std::vector<std::string> columns = fields (glyph);
  for (unsigned coordinate = 2; coordinate != 10; ++coordinate)
    {
      std::string changed;
      for (unsigned i = 0; i != columns.size (); ++i)
        { if (i) changed += '\t'; changed += i == coordinate ? "99" : columns[i]; }
      check (!consume (source, tokens, replace (protocol, glyph, changed), problem, meaning)
             && problem == "ICKY_SOURCE_SPAN", "all-eight-UTF8-coordinates-bound");
    }
  std::vector<lexeme> changed = tokens;
  changed[3].beginning = 7;
  check (!consume (source, changed, protocol, problem, meaning)
         && problem == "ICKY_SOURCE_MAP", "changed-compiler-map");
  changed = tokens; changed[1].written = "↚";
  check (!consume (source, changed, protocol, problem, meaning), "neighboring-glyph-not-substituted");
  std::string equal_source = replace (source, "←", "=");
  changed = {{lexeme_kind::name,"x",0,1},{lexeme_kind::glyph,"=",2,3},
             {lexeme_kind::opening,"(",4,5},{lexeme_kind::natural,"010",6,9},
             {lexeme_kind::closing,")",10,11}};
  check (!consume (equal_source, changed, protocol, problem, meaning), "ASCII-rewrite-not-source-identity");
  check (!consume (std::string ("\xc0\xaf"), tokens, protocol, problem, meaning)
         && problem == "ICKY_SOURCE_UTF8", "non-scalar-UTF8");
  constants (directory);
  names (directory);
  printf ("assertions\t%u\n", assertions);
}
