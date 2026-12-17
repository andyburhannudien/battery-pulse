.PHONY: build test cli icon app run dmg install uninstall clean

build:
	swift build

test:
	swift run BatteryPulseSelfTest

cli:
	swift build -c release --product batterypulse

icon:
	swift scripts/make-icon.swift Resources/AppIcon.icns

app:
	./scripts/build-app.sh

run: app
	open dist/BatteryPulse.app

dmg: app
	./scripts/make-dmg.sh

install:
	@test -d dist/BatteryPulse.app || (echo "error: dist/BatteryPulse.app not found. Run 'make app' first." >&2; exit 1)
	install -d /Applications /usr/local/bin
	rm -rf /Applications/BatteryPulse.app
	ditto dist/BatteryPulse.app /Applications/BatteryPulse.app
	install -m 755 dist/BatteryPulse.app/Contents/Resources/batterypulse /usr/local/bin/batterypulse

uninstall:
	rm -rf /Applications/BatteryPulse.app
	rm -f /usr/local/bin/batterypulse
	rm -f "$(HOME)/Library/LaunchAgents/dev.batterypulse.app.plist"
	rm -rf "$(HOME)/Library/Application Support/BatteryPulse"
	@echo "Removed BatteryPulse.app, batterypulse CLI, login item and history."

clean:
	swift package clean
	rm -rf dist
