%option noyywrap noinput nounput nodefault never-interactive
%s after_value expression

%{
#include "parser.h"

static int line = 1;
static int column = 1;
static int arrays;
static int expressions;

static void locate(const char *text, int length) {
    yylloc.first_line = line;
    yylloc.first_column = column;
    for (int i = 0; i < length; ++i) {
        if (text[i] == '\n') {
            ++line;
            column = 1;
        } else {
            ++column;
        }
    }
    yylloc.last_line = line;
    yylloc.last_column = column;
}

#define YY_USER_ACTION locate(yytext, yyleng);
#define END_VALUE() BEGIN(arrays ? after_value : INITIAL)
%}

%%

[ \t\r\n]+                      {}
"$["                            { BEGIN(INITIAL); return dict_open; }
"^("                            { ++expressions; BEGIN(expression); return expr_open; }
<expression>")"                  { if (--expressions == 0) END_VALUE(); return ')'; }
"{"                             { ++arrays; BEGIN(INITIAL); return '{'; }
"}"                             { if (arrays > 0) --arrays; END_VALUE(); return '}'; }
"]"                             { END_VALUE(); return ']'; }
<after_value>"."                 { BEGIN(INITIAL); return '.'; }
<INITIAL>[0-9]*\.[0-9]+          { END_VALUE(); return number; }
<expression>[0-9]*\.[0-9]+       { return number; }
<expression>[0-9]+               { return integer; }
<expression>sqrt("()")?          { return sqrt_op; }
<expression>abs("()")?           { return abs_op; }
[_a-z]+                         { return name; }
[:,;+]                          { return yytext[0]; }
<<EOF>>                         { locate("", 0); return 0; }
.                               { return invalid; }

%%

int config_parse(const char *text, int length) {
    YY_BUFFER_STATE buffer = yy_scan_bytes(text, length);
    int result = yyparse();
    yy_delete_buffer(buffer);
    yylex_destroy();
    return result;
}
