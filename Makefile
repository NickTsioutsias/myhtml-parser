# Compiler and flags
CC = gcc
LEX = flex
YACC = bison
CFLAGS = -g -Wall
YFLAGS = -d -v

# Source files
LEX_SRC = src/lexer.l
YACC_SRC = src/parser.y
MAIN_SRC = src/main.c

# Output executable
TARGET = myParser.exe

# Default target
all: $(TARGET)

# Generate C files from Flex and Bison
lex.yy.c: $(LEX_SRC)
	$(LEX) $(LEX_SRC)

parser.tab.c parser.tab.h: $(YACC_SRC)
	$(YACC) $(YFLAGS) $(YACC_SRC)

# Compile and link
$(TARGET): lex.yy.c parser.tab.c $(MAIN_SRC)
	$(CC) $(CFLAGS) -o $(TARGET) parser.tab.c lex.yy.c $(MAIN_SRC) -lfl

# Clean generated files
clean:
	rm -f lex.yy.c parser.tab.c parser.tab.h parser.output $(TARGET) *.o

# Run tests
test: $(TARGET)
	@echo "Testing valid files..."
	@for file in tests/valid/*.myhtml; do \
		echo "Testing $$file"; \
		./$(TARGET) $$file; \
		echo "-------------------"; \
	done
	@echo "Testing invalid files..."
	@for file in tests/invalid/*.myhtml; do \
		echo "Testing $$file"; \
		./$(TARGET) $$file; \
		echo "-------------------"; \
	done

.PHONY: all clean test