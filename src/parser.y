%locations
%define parse.error detailed
%define parse.lac full

%code requires {
    typedef struct {
        const char *text;
        int length;
    } lexeme;

    typedef struct value value;
}

%code {
    int yylex(void);
    void config_error(YYLTYPE span, const char *message);

    void config_emit(value *item);
    int config_declare(lexeme name, value *item, YYLTYPE span);
    value *config_reference(lexeme name, YYLTYPE span);
    value *config_number(lexeme text, YYLTYPE span);
    value *config_array(void);
    value *config_array_append(value *array, value *item);
    value *config_dict(void);
    value *config_dict_insert(value *dict, lexeme key, value *item, YYLTYPE span);
    value *config_add(value *left, value *right, YYLTYPE span);
    value *config_sqrt(value *item, YYLTYPE span);
    value *config_abs(value *item, YYLTYPE span);

    static void yyerror(const char *message) {
        config_error(yylloc, message);
    }
}

%union {
    lexeme text;
    value *item;
}

%token <text> number "number" integer "integer" name_token "name"
%token dict_open "$[" expr_open "^(" sqrt_op "sqrt" abs_op "abs" invalid "invalid character"
%type <item> value array elements dict entries expression postfix

%%

document:
    %empty
  | document name_token ':' value ';' { if (!config_declare($2, $4, @2)) YYABORT; }
  | document value                    { config_emit($2); }
;

value:
    number { if (!($$ = config_number($1, @1))) YYABORT; }
  | array
  | dict
  | expression
;

array:
    '{' '}'              { $$ = config_array(); }
  | '{' elements '}'    { $$ = $2; }
  | '{' elements '.' '}' { $$ = $2; }
;

elements:
    value              { $$ = config_array_append(config_array(), $1); }
  | elements '.' value { $$ = config_array_append($1, $3); }
;

dict:
    dict_open ']'             { $$ = config_dict(); }
  | dict_open entries ']'     { $$ = $2; }
  | dict_open entries ',' ']' { $$ = $2; }
;

entries:
    name_token ':' value {
        if (!($$ = config_dict_insert(config_dict(), $1, $3, @1))) YYABORT;
    }
  | entries ',' name_token ':' value {
        if (!($$ = config_dict_insert($1, $3, $5, @3))) YYABORT;
    }
;

expression:
    expr_open postfix ')' { $$ = $2; }
;

postfix:
    name_token          { if (!($$ = config_reference($1, @1))) YYABORT; }
  | number              { if (!($$ = config_number($1, @1))) YYABORT; }
  | integer             { if (!($$ = config_number($1, @1))) YYABORT; }
  | expression
  | postfix postfix '+' { if (!($$ = config_add($1, $2, @3))) YYABORT; }
  | postfix sqrt_op     { if (!($$ = config_sqrt($1, @2))) YYABORT; }
  | postfix abs_op      { if (!($$ = config_abs($1, @2))) YYABORT; }
;
