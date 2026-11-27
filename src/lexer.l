%option noyywrap noinput nounput nodefault never-interactive stack
%s array_value array_separator dictionary expression

%{
#include "parser.h"

int config_has_constant(lexeme name);

static int line = 1;
static int column = 1;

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

static int token_text(int token, const char *text, int length) {
    yylval.text = (lexeme){text, length};
    return token;
}

static int postfix_name(int operation, const char *text, int length) {
    lexeme name = {text, length};
    if (!config_has_constant(name)) return operation;
    return token_text(name_token, text, length);
}

#define YY_USER_ACTION locate(yytext, yyleng);
#define END_VALUE() if (YY_START == array_value) BEGIN(array_separator)
#define CLOSE_VALUE() do { yy_pop_state(); END_VALUE(); } while (0)
%}

%%

[ \t\r\n]+                                    {}
"$["                                          { yy_push_state(dictionary); return dict_open; }
"^("                                          { yy_push_state(expression); return expr_open; }
"{"                                           { yy_push_state(array_value); return '{'; }
<dictionary>"]"                               { CLOSE_VALUE(); return ']'; }
<expression>")"                               { CLOSE_VALUE(); return ')'; }
<array_value,array_separator>"}"              { CLOSE_VALUE(); return '}'; }
<array_separator>"."                          { BEGIN(array_value); return '.'; }
<INITIAL,array_value,dictionary,expression>[0-9]*\.[0-9]+ {
    END_VALUE();
    return token_text(number, yytext, yyleng);
}
<expression>[0-9]+                            { return token_text(integer, yytext, yyleng); }
<expression>"sqrt()"                          { return sqrt_op; }
<expression>"sqrt"                            { return postfix_name(sqrt_op, yytext, yyleng); }
<expression>"abs()"                           { return abs_op; }
<expression>"abs"                             { return postfix_name(abs_op, yytext, yyleng); }
[_a-z]+                                       { return token_text(name_token, yytext, yyleng); }
[:,;+]                                        { return yytext[0]; }
<<EOF>>                                       { locate("", 0); return 0; }
.                                             { return invalid; }

%%

int config_parse(const char *text, int length) {
    YY_BUFFER_STATE buffer = yy_scan_bytes(text, length);
    BEGIN(INITIAL);
    int result = yyparse();
    yy_delete_buffer(buffer);
    yylex_destroy();
    return result;
}
