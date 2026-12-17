.PHONY: build bundle install run clean

# Alles läuft über build.sh (wie bei OK Farbeimer / OK Dateiverschiebesoftware)
build bundle:
	./build.sh

install run:
	./build.sh install

clean:
	rm -rf build
