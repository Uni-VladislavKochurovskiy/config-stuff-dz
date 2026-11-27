%locations
%define parse.error detailed
%define parse.lac full

%code {
    int yylex(void);
    void config_error(int line, int column, const char *message);

    static void yyerror(const char *message) {
        config_error(yylloc.first_line, yylloc.first_column, message);
    }
}

%token number "number" integer "integer" name "name"
%token dict_open "$[" expr_open "^(" sqrt_op "sqrt" abs_op "abs" invalid "invalid character"

%%

document:
    %empty
  | document name ':' value ';'
  | document value
;

value:
    number
  | array
  | dict
  | expression
;

array:
    '{' '}'
  | '{' elements '}'
  | '{' elements '.' '}'
;

elements:
    value
  | elements '.' value
;

dict:
    dict_open ']'
  | dict_open entries ']'
  | dict_open entries ',' ']'
;

entries:
    name ':' value
  | entries ',' name ':' value
;

expression:
    expr_open postfix ')'
;

postfix:
    name
  | number
  | integer
  | expression
  | postfix postfix '+'
  | postfix sqrt_op
  | postfix abs_op
;
