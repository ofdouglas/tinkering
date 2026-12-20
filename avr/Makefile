PROJECTS := $(sort $(patsubst %/Makefile,%,$(wildcard */Makefile)))

.PHONY: all clean $(PROJECTS)

all: $(PROJECTS)

$(PROJECTS):
	$(MAKE) -C $@

clean:
	@for project in $(PROJECTS); do $(MAKE) -C $$project clean; done
