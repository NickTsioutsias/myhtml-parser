%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* External variables από τον lexer */
extern int line_number;
extern char* yytext;
extern int yylex();
extern FILE* yyin;

void yyerror(const char* s);

/* Μετρητής για semantic errors */
int semantic_errors = 0;

/* Μεταβλητές για το ερώτημα 2 */
char title_buffer[1024];  /* Buffer για το title text */
int in_title = 0;         /* Flag για να ξέρουμε αν είμαστε μέσα σε title */

/* Μεταβλητές για το ερώτημα 3 */
int expected_checkboxes = -1;  /* -1 σημαίνει ότι δεν έχει οριστεί */
int actual_checkboxes = 0;     /* Πραγματικός αριθμός checkboxes */
int in_form = 0;              /* Flag για να ξέρουμε αν είμαστε μέσα σε form */

/* Για έλεγχο μοναδικότητας IDs (ερώτημα 2b) */
#define MAX_IDS 1000
char* id_list[MAX_IDS];
int id_count = 0;

int check_duplicate_id(char* id);
void add_id(char* id);
void reset_ids();
int is_valid_url(char* url);
int is_valid_style(char* style);

%}

/* ===== ΟΡΙΣΜΟΙ TOKENS ===== */
/* Tokens που επιστρέφει ο lexer */

/* Κύρια tags */
%token MYHTML_START MYHTML_END
%token HEAD_START HEAD_END
%token BODY_START BODY_END
%token TITLE_START TITLE_END

/* Body element tags */
%token P_START_OPEN P_END
%token A_START_OPEN A_END
%token IMG_START_OPEN
%token FORM_START_OPEN FORM_END
%token DIV_START_OPEN DIV_END
%token INPUT_START_OPEN
%token LABEL_START_OPEN LABEL_END
%token META_START_OPEN

/* Attributes */
%token ID_ATTR STYLE_ATTR HREF_ATTR SRC_ATTR ALT_ATTR
%token WIDTH_ATTR HEIGHT_ATTR TYPE_ATTR VALUE_ATTR
%token FOR_ATTR CHARSET_ATTR NAME_ATTR CONTENT_ATTR
%token CHECKBOX_COUNT_ATTR  /* Νέο custom attribute για Ερώτημα 3 */

/* Ειδικά σύμβολα */
%token CLOSE_BRACKET OPEN_BRACKET SLASH EQUALS

/* Τιμές */
%token <string> QUOTED_STRING
%token <string> TEXT
%token <number> NUMBER

/* Union για τους τύπους δεδομένων */
%union {
    char* string;
    int number;
}

/* Καθορισμός της αρχής της γραμματικής */
%start document

%%

/* ===== ΓΡΑΜΜΑΤΙΚΗ ΚΑΝΟΝΕΣ ===== */

/* Το κύριο έγγραφο */
document:
    MYHTML_START myhtml_content MYHTML_END {
        printf("✓ Το αρχείο είναι συντακτικά ορθό!\n");
    }
    ;

/* Περιεχόμενο του MYHTML */
myhtml_content:
    head_element body_element
    | body_element
    ;

/* ===== HEAD SECTION ===== */
head_element:
    HEAD_START head_content HEAD_END
    ;

head_content:
    title_element meta_list
    ;

title_element:
    TITLE_START {
        in_title = 1;
        title_buffer[0] = '\0';  /* Καθαρίζουμε το buffer */
    } 
    title_text TITLE_END {
        in_title = 0;
        /* Έλεγχος μήκους title (max 60 χαρακτήρες) - Ερώτημα 2a */
        int len = strlen(title_buffer);
        if (len > 60) {
            fprintf(stderr, "⚠ Προειδοποίηση (γραμμή %d): Το title έχει %d χαρακτήρες (max: 60)\n", 
                    line_number, len);
            semantic_errors++;
        }
    }
    ;

title_text:
    title_text TEXT {
        /* Προσθήκη text στο buffer αν είμαστε μέσα σε title */
        if (in_title) {
            if (strlen(title_buffer) > 0) {
                strcat(title_buffer, " ");  /* Space μεταξύ των tokens */
            }
            strcat(title_buffer, $2);
        }
    }
    | TEXT {
        if (in_title) {
            strcpy(title_buffer, $1);
        }
    }
    | /* empty */
    ;

meta_list:
    meta_list meta_element
    | /* empty */
    ;

meta_element:
    META_START_OPEN meta_attributes CLOSE_BRACKET
    ;

meta_attributes:
    CHARSET_ATTR QUOTED_STRING
    | NAME_ATTR QUOTED_STRING CONTENT_ATTR QUOTED_STRING
    ;

/* ===== BODY SECTION ===== */
body_element:
    BODY_START body_content BODY_END
    ;

body_content:
    body_items
    | /* empty */
    ;

body_items:
    body_items body_item
    | body_item
    ;

body_item:
    p_element
    | a_element  
    | img_element
    | form_element
    | div_element
    ;

/* ===== PARAGRAPH ELEMENT ===== */
p_element:
    P_START_OPEN p_attributes CLOSE_BRACKET p_content P_END
    ;

p_attributes:
    ID_ATTR QUOTED_STRING optional_style_attr {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
    }
    | ID_ATTR QUOTED_STRING {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
    }
    ;

optional_style_attr:
    STYLE_ATTR QUOTED_STRING {
        /* Έλεγχος style format (Ερώτημα 2g) */
        if (!is_valid_style($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρο style format '%s'\n", 
                    line_number, $2);
            semantic_errors++;
        }
    }
    ;

p_content:
    text_content
    | /* empty */
    ;

text_content:
    text_content TEXT {
        /* Συνένωση πολλαπλών TEXT tokens */
    }
    | TEXT
    ;

/* ===== ANCHOR ELEMENT ===== */
a_element:
    A_START_OPEN a_attributes CLOSE_BRACKET a_content A_END
    ;

a_attributes:
    ID_ATTR QUOTED_STRING HREF_ATTR QUOTED_STRING {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
        /* Έλεγχος URL format για href (Ερώτημα 2c) */
        if (!is_valid_url($4)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρο URL format '%s' στο href\n", 
                    line_number, $4);
            semantic_errors++;
        }
    }
    | HREF_ATTR QUOTED_STRING ID_ATTR QUOTED_STRING {
        if (check_duplicate_id($4)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $4);
            semantic_errors++;
        }
        add_id($4);
        /* Έλεγχος URL format για href (Ερώτημα 2c) */
        if (!is_valid_url($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρο URL format '%s' στο href\n", 
                    line_number, $2);
            semantic_errors++;
        }
    }
    ;

a_content:
    text_content
    | img_element
    | img_element text_content
    | text_content img_element
    | /* empty */
    ;

/* ===== IMAGE ELEMENT ===== */
img_element:
    IMG_START_OPEN img_attributes CLOSE_BRACKET
    ;

img_attributes:
    img_all_attrs
    ;

/* Επιτρέπουμε τα attributes σε οποιαδήποτε σειρά */
img_all_attrs:
    ID_ATTR QUOTED_STRING SRC_ATTR QUOTED_STRING ALT_ATTR QUOTED_STRING img_optional_attrs {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
        /* Έλεγχος URL format για src (Ερώτημα 2d) */
        if (!is_valid_url($4)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρο URL format '%s' στο src\n", 
                    line_number, $4);
            semantic_errors++;
        }
    }
    | ID_ATTR QUOTED_STRING ALT_ATTR QUOTED_STRING SRC_ATTR QUOTED_STRING img_optional_attrs {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
        /* Έλεγχος URL format για src (Ερώτημα 2d) */
        if (!is_valid_url($6)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρο URL format '%s' στο src\n", 
                    line_number, $6);
            semantic_errors++;
        }
    }
    | SRC_ATTR QUOTED_STRING ID_ATTR QUOTED_STRING ALT_ATTR QUOTED_STRING img_optional_attrs {
        if (check_duplicate_id($4)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $4);
            semantic_errors++;
        }
        add_id($4);
        /* Έλεγχος URL format για src (Ερώτημα 2d) */
        if (!is_valid_url($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρο URL format '%s' στο src\n", 
                    line_number, $2);
            semantic_errors++;
        }
    }
    | SRC_ATTR QUOTED_STRING ALT_ATTR QUOTED_STRING ID_ATTR QUOTED_STRING img_optional_attrs {
        if (check_duplicate_id($6)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $6);
            semantic_errors++;
        }
        add_id($6);
        /* Έλεγχος URL format για src (Ερώτημα 2d) */
        if (!is_valid_url($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρο URL format '%s' στο src\n", 
                    line_number, $2);
            semantic_errors++;
        }
    }
    | ALT_ATTR QUOTED_STRING ID_ATTR QUOTED_STRING SRC_ATTR QUOTED_STRING img_optional_attrs {
        if (check_duplicate_id($4)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $4);
            semantic_errors++;
        }
        add_id($4);
        /* Έλεγχος URL format για src (Ερώτημα 2d) */
        if (!is_valid_url($6)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρο URL format '%s' στο src\n", 
                    line_number, $6);
            semantic_errors++;
        }
    }
    | ALT_ATTR QUOTED_STRING SRC_ATTR QUOTED_STRING ID_ATTR QUOTED_STRING img_optional_attrs {
        if (check_duplicate_id($6)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $6);
            semantic_errors++;
        }
        add_id($6);
        /* Έλεγχος URL format για src (Ερώτημα 2d) */
        if (!is_valid_url($4)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρο URL format '%s' στο src\n", 
                    line_number, $4);
            semantic_errors++;
        }
    }
    ;

img_optional_attrs:
    WIDTH_ATTR NUMBER HEIGHT_ATTR NUMBER
    | HEIGHT_ATTR NUMBER WIDTH_ATTR NUMBER
    | WIDTH_ATTR NUMBER
    | HEIGHT_ATTR NUMBER
    | /* empty */
    ;

/* ===== FORM ELEMENT ===== */
form_element:
    FORM_START_OPEN form_attributes CLOSE_BRACKET {
        in_form = 1;
        actual_checkboxes = 0;  /* Μηδενισμός counter */
    } 
    form_content FORM_END {
        in_form = 0;
        /* Έλεγχος αν ο αριθμός checkboxes ταιριάζει (Ερώτημα 3) */
        if (expected_checkboxes >= 0) {
            if (actual_checkboxes != expected_checkboxes) {
                fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Η φόρμα δηλώνει %d checkboxes αλλά έχει %d\n", 
                        line_number, expected_checkboxes, actual_checkboxes);
                semantic_errors++;
            }
            if (actual_checkboxes == 0) {
                fprintf(stderr, "⚠ Σφάλμα: Το checkbox_count attribute χρησιμοποιείται χωρίς checkboxes στη φόρμα\n");
                semantic_errors++;
            }
            expected_checkboxes = -1;  /* Reset */
        }
    }
    ;

form_attributes:
    ID_ATTR QUOTED_STRING optional_style_attr {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
    }
    | ID_ATTR QUOTED_STRING {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
    }
    | ID_ATTR QUOTED_STRING CHECKBOX_COUNT_ATTR QUOTED_STRING optional_style_attr {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
        expected_checkboxes = atoi($4);  /* Μετατροπή string σε int */
    }
    | ID_ATTR QUOTED_STRING CHECKBOX_COUNT_ATTR QUOTED_STRING {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
        expected_checkboxes = atoi($4);  /* Μετατροπή string σε int */
    }
    ;

form_content:
    form_items
    ;

form_items:
    form_items form_item
    | form_item
    ;

form_item:
    input_element
    | label_element
    ;

/* ===== INPUT ELEMENT ===== */
input_element:
    INPUT_START_OPEN input_attributes CLOSE_BRACKET
    ;

input_attributes:
    ID_ATTR QUOTED_STRING TYPE_ATTR QUOTED_STRING input_optional_attrs {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
        /* Έλεγχος τύπων input (Ερώτημα 2e) */
        if (strcmp($4, "text") != 0 && strcmp($4, "checkbox") != 0 && 
            strcmp($4, "radio") != 0 && strcmp($4, "submit") != 0) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρος τύπος input '%s'\n", 
                    line_number, $4);
            semantic_errors++;
        }
        /* Μέτρημα checkboxes για Ερώτημα 3 */
        if (in_form && strcmp($4, "checkbox") == 0) {
            actual_checkboxes++;
        }
    }
    | TYPE_ATTR QUOTED_STRING ID_ATTR QUOTED_STRING input_optional_attrs {
        if (check_duplicate_id($4)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $4);
            semantic_errors++;
        }
        add_id($4);
        /* Έλεγχος τύπων input */
        if (strcmp($2, "text") != 0 && strcmp($2, "checkbox") != 0 && 
            strcmp($2, "radio") != 0 && strcmp($2, "submit") != 0) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Μη έγκυρος τύπος input '%s'\n", 
                    line_number, $2);
            semantic_errors++;
        }
        /* Μέτρημα checkboxes για Ερώτημα 3 */
        if (in_form && strcmp($2, "checkbox") == 0) {
            actual_checkboxes++;
        }
    }
    ;

input_optional_attrs:
    VALUE_ATTR QUOTED_STRING STYLE_ATTR QUOTED_STRING
    | STYLE_ATTR QUOTED_STRING VALUE_ATTR QUOTED_STRING
    | VALUE_ATTR QUOTED_STRING
    | STYLE_ATTR QUOTED_STRING
    | /* empty */
    ;

/* ===== LABEL ELEMENT ===== */
label_element:
    LABEL_START_OPEN label_attributes CLOSE_BRACKET label_content LABEL_END
    ;

label_attributes:
    ID_ATTR QUOTED_STRING FOR_ATTR QUOTED_STRING optional_style_attr {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
        /* Έλεγχος ότι το for αντιστοιχεί σε υπάρχον input id (Ερώτημα 2f) */
        /* Σημείωση: Δεν μπορούμε να ελέγξουμε αν είναι input τώρα, 
           μόνο αν το ID υπάρχει γενικά */
        int found = 0;
        for (int i = 0; i < id_count; i++) {
            if (strcmp(id_list[i], $4) == 0) {
                found = 1;
                break;
            }
        }
        if (!found) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το label for='%s' αναφέρεται σε ανύπαρκτο ID\n", 
                    line_number, $4);
            semantic_errors++;
        }
    }
    | ID_ATTR QUOTED_STRING FOR_ATTR QUOTED_STRING {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
        int found = 0;
        for (int i = 0; i < id_count; i++) {
            if (strcmp(id_list[i], $4) == 0) {
                found = 1;
                break;
            }
        }
        if (!found) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το label for='%s' αναφέρεται σε ανύπαρκτο ID\n", 
                    line_number, $4);
            semantic_errors++;
        }
    }
    | FOR_ATTR QUOTED_STRING ID_ATTR QUOTED_STRING optional_style_attr {
        if (check_duplicate_id($4)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $4);
            semantic_errors++;
        }
        add_id($4);
        int found = 0;
        for (int i = 0; i < id_count; i++) {
            if (strcmp(id_list[i], $2) == 0) {
                found = 1;
                break;
            }
        }
        if (!found) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το label for='%s' αναφέρεται σε ανύπαρκτο ID\n", 
                    line_number, $2);
            semantic_errors++;
        }
    }
    | FOR_ATTR QUOTED_STRING ID_ATTR QUOTED_STRING {
        if (check_duplicate_id($4)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $4);
            semantic_errors++;
        }
        add_id($4);
        int found = 0;
        for (int i = 0; i < id_count; i++) {
            if (strcmp(id_list[i], $2) == 0) {
                found = 1;
                break;
            }
        }
        if (!found) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το label for='%s' αναφέρεται σε ανύπαρκτο ID\n", 
                    line_number, $2);
            semantic_errors++;
        }
    }
    ;

label_content:
    text_content
    | /* empty */
    ;

/* ===== DIV ELEMENT ===== */
div_element:
    DIV_START_OPEN div_attributes CLOSE_BRACKET div_content DIV_END
    ;

div_attributes:
    ID_ATTR QUOTED_STRING optional_style_attr {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
    }
    | ID_ATTR QUOTED_STRING {
        if (check_duplicate_id($2)) {
            fprintf(stderr, "⚠ Σφάλμα (γραμμή %d): Το id '%s' χρησιμοποιείται ήδη\n", 
                    line_number, $2);
            semantic_errors++;
        }
        add_id($2);
    }
    ;

div_content:
    div_items
    | text_content
    | /* empty */
    ;

div_items:
    div_items div_item
    | div_item
    ;

div_item:
    p_element
    | a_element
    | img_element
    | form_element
    ;

%%

/* ===== C FUNCTIONS ===== */

/* Συνάρτηση για error reporting */
void yyerror(const char* s) {
    fprintf(stderr, "❌ Συντακτικό σφάλμα στη γραμμή %d: %s\n", line_number, s);
    if (strlen(yytext) > 0) {
        fprintf(stderr, "   Κοντά στο: '%s'\n", yytext);
    }
}

/* Έλεγχος για duplicate IDs */
int check_duplicate_id(char* id) {
    for (int i = 0; i < id_count; i++) {
        if (strcmp(id_list[i], id) == 0) {
            return 1; /* Βρέθηκε duplicate */
        }
    }
    return 0;
}

/* Προσθήκη ID στη λίστα */
void add_id(char* id) {
    if (id_count < MAX_IDS) {
        id_list[id_count] = (char*)malloc(strlen(id) + 1);
        strcpy(id_list[id_count], id);
        id_count++;
    }
}

/* Καθαρισμός της λίστας IDs */
void reset_ids() {
    for (int i = 0; i < id_count; i++) {
        free(id_list[i]);
    }
    id_count = 0;
}

/* Συνάρτηση που επιστρέφει τον αριθμό των semantic errors */
int get_semantic_errors() {
    return semantic_errors;
}

/* Έλεγχος για έγκυρο style format (Ερώτημα 2g) */
int is_valid_style(char* style) {
    char* temp = strdup(style);
    char* token = strtok(temp, ";");
    int has_properties = 0;
    
    while (token != NULL) {
        /* Αφαίρεση whitespace */
        while (*token == ' ') token++;
        if (strlen(token) == 0) {
            token = strtok(NULL, ";");
            continue;
        }
        
        /* Έλεγχος για property:value format */
        char* colon = strchr(token, ':');
        if (!colon) {
            free(temp);
            return 0;  /* Δεν υπάρχει : */
        }
        
        /* Πάρε το property name */
        *colon = '\0';
        char* property = token;
        char* value = colon + 1;
        
        /* Trim whitespace */
        while (*property == ' ') property++;
        while (*value == ' ') value++;
        
        /* Έλεγχος για έγκυρα properties */
        if (strcmp(property, "background_color") != 0 &&
            strcmp(property, "color") != 0 &&
            strcmp(property, "font_family") != 0 &&
            strcmp(property, "font_size") != 0) {
            fprintf(stderr, "⚠ Προειδοποίηση: Άγνωστο style property '%s'\n", property);
            free(temp);
            return 0;
        }
        
        /* Ειδικός έλεγχος για font_size */
        if (strcmp(property, "font_size") == 0) {
            int len = strlen(value);
            if (len < 3) {
                free(temp);
                return 0;
            }
            /* Πρέπει να τελειώνει σε px ή % */
            if (!(strstr(value, "px") || strstr(value, "%"))) {
                fprintf(stderr, "⚠ Προειδοποίηση: Το font_size πρέπει να τελειώνει σε 'px' ή '%%'\n");
                free(temp);
                return 0;
            }
        }
        
        has_properties = 1;
        token = strtok(NULL, ";");
    }
    
    free(temp);
    return has_properties;
}
int is_valid_url(char* url) {
    /* Absolute URL: http:// ή https:// */
    if (strncmp(url, "http://", 7) == 0 || strncmp(url, "https://", 8) == 0) {
        return 1;
    }
    
    /* Relative URL: ξεκινάει με / ή ./ ή ../ ή είναι απλό filename */
    if (url[0] == '/' || 
        strncmp(url, "./", 2) == 0 || 
        strncmp(url, "../", 3) == 0 ||
        (strchr(url, '/') != NULL) ||  /* path/to/file */
        (strchr(url, '.') != NULL)) {   /* file.ext */
        return 1;
    }
    
    /* Anchor link: #element_id */
    if (url[0] == '#' && strlen(url) > 1) {
        /* Έλεγχος αν το element_id υπάρχει */
        char* anchor_id = url + 1;  /* Skip the # */
        for (int i = 0; i < id_count; i++) {
            if (strcmp(id_list[i], anchor_id) == 0) {
                return 1;  /* Βρέθηκε το ID */
            }
        }
        fprintf(stderr, "⚠ Προειδοποίηση: Το anchor link '%s' αναφέρεται σε ανύπαρκτο ID\n", url);
        return 0;
    }
    
    return 0;
}