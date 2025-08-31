%{
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "parser.tab.h"

/* Μετρητής γραμμών για error reporting */
int line_number = 1;

/* Βοηθητική συνάρτηση για να αντιγράφουμε strings */
char* copy_string(char* str) {
    char* new_str = (char*)malloc(strlen(str) + 1);
    strcpy(new_str, str);
    return new_str;
}
%}

/* Start conditions για διαφορετικά contexts */
%x IN_TAG

/* ΟΡΙΣΜΟΙ */
DIGIT           [0-9]
LETTER          [a-zA-Z]
WHITESPACE      [ \t]
NEWLINE         [\n\r]
STRING_DOUBLE   \"([^\"\\]|\\.)*\"
STRING_SINGLE   \'([^\'\\]|\\.)*\'
STRING          {STRING_DOUBLE}|{STRING_SINGLE}

%%

"<!--"([^-]|"-"[^-]|"--"[^>])*"-->" {
    for(int i = 0; i < strlen(yytext); i++) {
        if(yytext[i] == '\n') line_number++;
    }
}

    /* OPENING TAGS - ξεκινούν το IN_TAG state */
"<MYHTML>"      { return MYHTML_START; }
"<head>"        { return HEAD_START; }
"<body>"        { return BODY_START; }
"<title>"       { return TITLE_START; }

"<p"            { BEGIN(IN_TAG); return P_START_OPEN; }
"<a"            { BEGIN(IN_TAG); return A_START_OPEN; }
"<img"          { BEGIN(IN_TAG); return IMG_START_OPEN; }
"<form"         { BEGIN(IN_TAG); return FORM_START_OPEN; }
"<div"          { BEGIN(IN_TAG); return DIV_START_OPEN; }
"<input"        { BEGIN(IN_TAG); return INPUT_START_OPEN; }
"<label"        { BEGIN(IN_TAG); return LABEL_START_OPEN; }
"<meta"         { BEGIN(IN_TAG); return META_START_OPEN; }

    /* CLOSING TAGS */
"</MYHTML>"     { return MYHTML_END; }
"</head>"       { return HEAD_END; }
"</body>"       { return BODY_END; }
"</title>"      { return TITLE_END; }
"</p>"          { return P_END; }
"</a>"          { return A_END; }
"</form>"       { return FORM_END; }
"</div>"        { return DIV_END; }
"</label>"      { return LABEL_END; }

    /* ΚΑΝΟΝΕΣ ΜΟΝΟ ΜΕΣΑ ΣΕ TAGS */
<IN_TAG>{

    /* ATTRIBUTES */
    "id="           { return ID_ATTR; }
    "style="        { return STYLE_ATTR; }
    "href="         { return HREF_ATTR; }
    "src="          { return SRC_ATTR; }
    "alt="          { return ALT_ATTR; }
    "width="        { return WIDTH_ATTR; }
    "height="       { return HEIGHT_ATTR; }
    "type="         { return TYPE_ATTR; }
    "value="        { return VALUE_ATTR; }
    "for="          { return FOR_ATTR; }
    "charset="      { return CHARSET_ATTR; }
    "name="         { return NAME_ATTR; }
    "content="      { return CONTENT_ATTR; }
    "checkbox_count=" { return CHECKBOX_COUNT_ATTR; }  /* Custom attribute για Ερώτημα 3 */
    
    /* ΤΙΜΕΣ */
    {STRING} {
        yylval.string = (char*)malloc(strlen(yytext) - 1);
        strncpy(yylval.string, yytext + 1, strlen(yytext) - 2);
        yylval.string[strlen(yytext) - 2] = '\0';
        return QUOTED_STRING;
    }
    
    {DIGIT}+ {
        yylval.number = atoi(yytext);
        return NUMBER;
    }
    
    /* ΚΛΕΙΣΙΜΟ TAG */
    ">" {
        BEGIN(INITIAL);  /* Επιστροφή στο κανονικό state */
        return CLOSE_BRACKET;
    }
    
    /* WHITESPACE μέσα σε tags */
    {WHITESPACE}+   { /* Αγνοούμε */ }
    {NEWLINE}       { line_number++; }
}

    /* ΚΑΝΟΝΕΣ ΕΞΩ ΑΠΟ TAGS */
    
    /* ΚΕΙΜΕΝΟ */
[^<\n\t ]+ {
    yylval.string = copy_string(yytext);
    return TEXT;
}

    /* WHITESPACE και NEWLINES */
{WHITESPACE}+   { /* Αγνοούμε */ }
{NEWLINE}       { line_number++; }

    /* ΟΤΙΔΗΠΟΤΕ ΑΛΛΟ */
. {
    fprintf(stderr, "Λεξικό σφάλμα: Μη αναγνωρίσιμος χαρακτήρας '%s' στη γραμμή %d\n", 
            yytext, line_number);
}

%%

int yywrap() {
    return 1;
}