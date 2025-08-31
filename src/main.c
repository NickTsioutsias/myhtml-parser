#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* External declarations από parser και lexer */
extern FILE* yyin;           /* Το input file για τον lexer */
extern int yyparse();        /* Η κύρια συνάρτηση του parser */
extern int line_number;      /* Μετρητής γραμμών από τον lexer */
extern void reset_ids();     /* Καθαρισμός λίστας IDs από τον parser */
extern int get_semantic_errors();  /* Πάρε τον αριθμό των semantic errors */

/* Μεταβλητή για το όνομα του αρχείου */
char* filename = NULL;

/* Συνάρτηση για εκτύπωση του αρχείου στην οθόνη */
void print_file_content(const char* filename) {
    FILE* file = fopen(filename, "r");
    if (!file) {
        fprintf(stderr, "Σφάλμα: Δεν μπορώ να ανοίξω το αρχείο '%s' για ανάγνωση\n", filename);
        return;
    }
    
    printf("\n");
    printf("================================================================================\n");
    printf("ΠΕΡΙΕΧΟΜΕΝΟ ΑΡΧΕΙΟΥ: %s\n", filename);
    printf("================================================================================\n");
    
    char line[1024];
    int line_num = 1;
    while (fgets(line, sizeof(line), file)) {
        printf("%3d | %s", line_num++, line);
    }
    
    printf("================================================================================\n");
    printf("\n");
    
    fclose(file);
}

/* Συνάρτηση για έλεγχο της επέκτασης του αρχείου */
int check_file_extension(const char* filename) {
    const char* dot = strrchr(filename, '.');
    if (!dot || dot == filename) {
        return 0;  /* Δεν υπάρχει επέκταση */
    }
    
    /* Έλεγχος για .myhtml ή .html */
    if (strcmp(dot + 1, "myhtml") == 0 || strcmp(dot + 1, "html") == 0) {
        return 1;
    }
    
    return 0;
}

/* Κύρια συνάρτηση */
int main(int argc, char* argv[]) {
    /* Έλεγχος αριθμού arguments */
    if (argc != 2) {
        printf("\n Παράδειγμα: ./myParser.exe test.myhtml \n");
        return 1;
    }
    
    /* Αποθήκευση του ονόματος αρχείου */
    filename = argv[1];
    
    /* Έλεγχος επέκτασης αρχείου */
    if (!check_file_extension(filename)) {
        printf("Προειδοποίηση: Το αρχείο '%s' δεν έχει επέκταση .myhtml ή .html\n", filename);
        printf("  Συνεχίζω με την ανάλυση...\n\n");
    }
    
    /* Άνοιγμα του αρχείου */
    yyin = fopen(filename, "r");
    if (!yyin) {
        fprintf(stderr, "Σφάλμα: Δεν μπορώ να ανοίξω το αρχείο '%s'\n", filename);
        fprintf(stderr, "Βεβαιωθείτε ότι το αρχείο υπάρχει και έχετε δικαιώματα ανάγνωσης.\n");
        return 1;
    }
    
    /* Εκτύπωση του περιεχομένου του αρχείου */
    print_file_content(filename);
    
    /* Επαναφορά του file pointer στην αρχή για parsing */
    rewind(yyin);
    
    /* Αρχικοποίηση του line counter */
    line_number = 1;
    
    /* Καθαρισμός λίστας IDs */
    reset_ids();
    
    /* Εκτύπωση της αρχής της ανάλυσης */
    printf("ΑΝΑΛΥΣΗ ΑΡΧΕΙΟΥ\n");
    printf("────────────────────────────────────────────────────────────────\n");
    
    /* Κλήση του parser */
    int result = yyparse();
    
    /* Πάρε τον αριθμό των semantic errors */
    int sem_errors = get_semantic_errors();
    
    printf("────────────────────────────────────────────────────────────────\n");
    
    /* Εκτύπωση αποτελέσματος */
    if (result == 0 && sem_errors == 0) {
        printf("\n");
        printf("ΕΠΙΤΥΧΗΣ ΑΝΑΛΥΣΗ\n");
        printf("Το αρχείο '%s' είναι συντακτικά ορθό!\n", filename);
        printf("Αναλύθηκαν %d γραμμές κώδικα.\n", line_number);
        printf("\n");
    } else if (result != 0) {
        printf("\n");
        printf("ΑΠΟΤΥΧΙΑ ΑΝΑΛΥΣΗΣ\n");
        printf("Βρέθηκαν συντακτικά σφάλματα στο αρχείο.\n");
        printf("Η ανάλυση σταμάτησε στη γραμμή %d.\n", line_number);
        printf("Ελέγξτε τα σφάλματα που εμφανίστηκαν παραπάνω.\n");
        printf("\n");
    } else {
        printf("\n");
        printf("ΣΗΜΑΣΙΟΛΟΓΙΚΑ ΣΦΑΛΜΑΤΑ\n");
        printf("Το αρχείο είναι συντακτικά ορθό αλλά έχει\n");
        printf("%d σημασιολογικά σφάλματα/προειδοποιήσεις.\n", sem_errors);
        printf("Ελέγξτε τα μηνύματα παραπάνω.\n");
        printf("\n");
    }
    
    /* Κλείσιμο του αρχείου */
    fclose(yyin);
    
    /* Καθαρισμός μνήμης */
    reset_ids();
    
    /* Επιστροφή κατάλληλου exit code */
    if (result != 0) {
        return 1;  /* Συντακτικά σφάλματα */
    } else if (sem_errors > 0) {
        return 2;  /* Σημασιολογικά σφάλματα */
    }
    
    return 0;  /* Όλα OK */
}

/* 
 * Συνάρτηση που μπορεί να κληθεί από τον parser για να πάρει
 * το όνομα του αρχείου που αναλύεται
 */
const char* get_filename() {
    return filename ? filename : "unknown";
}