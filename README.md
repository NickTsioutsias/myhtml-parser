# myHTML Parser

Λεξικός και συντακτικός αναλυτής για τη γλώσσα myHTML, υλοποιημένος με Flex και Bison.

## Απαιτήσεις

- Flex (>= 2.6)
- Bison (>= 3.0)
- GCC compiler
- Make

## Εγκατάσταση

```bash
sudo apt-get install flex bison gcc make
```

## Compilation

```bash
make clean
make
```

## Χρήση

```bash
./myParser.exe <αρχείο.myhtml>
```

Παράδειγμα:
```bash
./myParser.exe tests/valid/test_simple.myhtml
```

## Testing

Για να τρέξουν όλα τα tests:
```bash
make test
```

## Exit Codes

- 0: Επιτυχής ανάλυση
- 1: Συντακτικά σφάλματα
- 2: Σημασιολογικά σφάλματα

## Δομή Project

```
myhtml-parser/
├── src/          # Πηγαίος κώδικας
├── tests/        # Test files
│   ├── valid/    # Έγκυρα αρχεία
│   └── invalid/  # Μη έγκυρα αρχεία
├── docs/         # Τεκμηρίωση
└── Makefile      # Build script
```

## Υλοποιημένες Λειτουργίες

- Συντακτική ανάλυση myHTML
- Έλεγχος μήκους title (max 60 χαρακτήρες)
- Έλεγχος μοναδικότητας IDs
- Έλεγχος URL format
- Έλεγχος input types
- Έλεγχος style attributes
- Custom checkbox_count για forms