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

version-patch:
	@NEW_TAG=$$(go run github.com/caarlos0/svu/v2@latest patch) && \
	git tag -a $$NEW_TAG -m "$$NEW_TAG" && \
	echo "✨ Successfully tagged local release: $$NEW_TAG" && \
	echo "👉 Push using: git push origin $$NEW_TAG"

version-minor:
	@NEW_TAG=$$(go run github.com/caarlos0/svu/v2@latest minor) && \
	git tag -a $$NEW_TAG -m "$$NEW_TAG" && \
	echo "✨ Successfully tagged local release: $$NEW_TAG" && \
	echo "👉 Push using: git push origin $$NEW_TAG"

version-major:
	@NEW_TAG=$$(go run github.com/caarlos0/svu/v2@latest major) && \
	git tag -a $$NEW_TAG -m "$$NEW_TAG" && \
	echo "✨ Successfully tagged local release: $$NEW_TAG" && \
	echo "👉 Push using: git push origin $$NEW_TAG"
