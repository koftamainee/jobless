.PHONY: build photos

build: photos
	go run tools/build-site.go

photos:
	go run tools/update-photos.go
