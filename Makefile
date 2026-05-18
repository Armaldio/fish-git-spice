.PHONY: all build test clean install

# Binary name
BINARY_NAME=git-spice-status

all: test build

build:
	go build -o $(BINARY_NAME) main.go

test:
	go test -v ./...

clean:
	rm -f $(BINARY_NAME)

install: build
	mkdir -p $(DESTDIR)$(HOME)/go/bin
	cp $(BINARY_NAME) $(DESTDIR)$(HOME)/go/bin/$(BINARY_NAME)
	@echo "Installed $(BINARY_NAME) to $(HOME)/go/bin/$(BINARY_NAME)"
	@echo "Make sure $(HOME)/go/bin is in your PATH!"
