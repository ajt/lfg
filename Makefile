.PHONY: app run install test clean

app:
	./Scripts/bundle.sh

run: app
	-pkill -x LFG
	open build/LFG.app

install: app
	-pkill -x LFG
	rm -rf /Applications/LFG.app
	cp -R build/LFG.app /Applications/LFG.app
	open /Applications/LFG.app

test:
	swift test

clean:
	rm -rf .build build
