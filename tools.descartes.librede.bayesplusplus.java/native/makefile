CXXFLAGS =	-O2 -g -Wall -fPIC -fmessage-length=0 -I"$(BAYES_PLUS_PLUS_INCLUDES)" -I"$(BOOST_ROOT)/include"

LDFLAGS = 	-shared -L"$(BAYES_PLUS_PLUS_LIB)"

LIB_NAME = 	BayesPlusPlus

SOURCES =	$(wildcard *.cpp)

HEADERS = 	$(wildcard *.hpp)

OBJS = 		$(addprefix $(BUILD_DIR)/,$(SOURCES:%.cpp=%.obj))

# Use static library for portability (self-contained)
# This embeds BayesFilter code directly into the wrapper library
# Priority: 1) Repository pre-built library, 2) User's home directory, 3) Dynamic linking
# Calculate repository path relative to native directory
BAYESFILTER_REPO = $(shell cd "$(dir $(firstword $(MAKEFILE_LIST)))" && pwd)/../lib/macosx/aarch64/libBayesFilter.a
BAYESFILTER_USER = $(BAYES_PLUS_PLUS_LIB)/libBayesFilter.a

ifeq ($(wildcard $(BAYESFILTER_REPO)),)
    # Repository library not found, check user directory
    ifeq ($(wildcard $(BAYESFILTER_USER)),)
        # Neither found, use dynamic linking (fallback)
        LIBS = -lBayesFilter
        $(warning BayesFilter static library not found. Using dynamic linking. Install Bayes++ or ensure libBayesFilter.a is in repository.)
    else
        # Use user's library
        LIBS = $(BAYESFILTER_USER)
        $(info Using user's BayesFilter library: $(BAYESFILTER_USER))
    endif
else
    # Use repository pre-built library (preferred for portability)
    LIBS = $(BAYESFILTER_REPO)
    $(info Using repository pre-built BayesFilter library: $(BAYESFILTER_REPO))
endif

TARGET =	$(LIB_PREFIX)$(LIB_NAME).$(LIB_EXTENSION)

$(BUILD_DIR)/%.obj: %.cpp $(HEADERS) makefile | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) -c -o $@ $<

$(BUILD_DIR)/$(TARGET):	$(OBJS)
	$(CXX) $(LDFLAGS) -o $(BUILD_DIR)/$(TARGET) $(OBJS) $(LIBS)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

all:	$(TARGET)

clean:
	rm -rf $(BUILD_DIR)