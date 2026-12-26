MOIL ?= moil
BUILD_DIR ?= build/bootstrap
MOIS_RELEASE_VERSION ?= 0.1.0-preview.1
export MOIL_BUILD_VERSION ?= 0.0.0-dev
# The seed bundle only emits the self-hosted compiler on native ARM64 hosts.
# MSYS make may omit OS even when running under MinGW.
HOST_SYSTEM := $(shell uname -s)
WINDOWS_HOST := $(filter Windows_NT MINGW% MSYS% CYGWIN% CLANGARM64%,$(OS) $(HOST_SYSTEM))
EXE_SUFFIX := $(if $(WINDOWS_HOST),.exe)
COMPILER_BUNDLE := $(BUILD_DIR)/mois-bootstrap$(EXE_SUFFIX)
VM_STAGE_IMAGE := $(BUILD_DIR)/vm-stage.mlbc
VM_DIFF_FIXTURES := StringInterpolation NumericVm NumericFlow Hello VmCalls VmComposite Identity TypedIrReturn TypedIrLocalReturn TypedIrCall TypedIrIfReturn TypedIrWhileReturn TypedIrIfLocal TypedCfgFlow TypedCfgParameters TypedCfgCallArgs TypedCfgArrayOwnership StaticMethods VmEnumMatch TypedCfgStraightLine TypedLet VmArraySet TypedCfgObjects FieldAssignment TypedCfgGenericConstructor GenericIndexedReceiver
NATIVE_FIXTURES := NumericVm NumericFlow NativeCalls
NATIVE_RUNTIME_FIXTURES := StringInterpolation Hello VmCalls VmComposite Identity TypedIrReturn TypedIrLocalReturn TypedIrCall TypedIrIfReturn TypedIrWhileReturn TypedIrIfLocal TypedCfgFlow TypedCfgParameters TypedCfgCallArgs TypedCfgArrayOwnership VmEquality VmStackOverflow NativeHostIo NativeMemory StaticMethods VmArrayPop VmArrayPopString VmArraySet VmEnumMatch VmVariantValue VmMatchNoArm Pulsar PulsarAlias VmUtf8 VmUtf8RoundTrip PulsarFailure PulsarNestedFailure PulsarMainFailure TypedCfgStraightLine TypedLet TypedCfgObjects FieldAssignment TypedCfgReferences TypedCfgGenericConstructor GenericIndexedReceiver NativeRuntimeNames
GENERIC_FIXTURES := Array Box GenericCalls GenericContext GenericFieldCall TraitBound BoundDispatch ClassBound BoundForward MethodBound StaticMethodBound DistinctMethods TwoTraitsOneClass MultiBound GenericIndexedReceiver
# Programs that end normally must free every block before exit.
NATIVE_OWNERSHIP_FIXTURES := Hello VmCalls VmComposite VmArraySet VmEquality TypedCfgArrayOwnership NativeHostIo NativeMemory StaticMethods VmArrayPop VmArrayPopString VmEnumMatch VmVariantValue VmUtf8RoundTrip TypedCfgStraightLine TypedCfgObjects FieldAssignment TypedCfgReferences TypedCfgGenericConstructor GenericIndexedReceiver NativeRuntimeNames
SDK_PATH = $(shell xcrun --show-sdk-path)
SDK_VERSION = $(shell xcrun --show-sdk-version)
STAGE1_IMAGE := $(BUILD_DIR)/stage1.mlbc
STAGE2_IMAGE := $(BUILD_DIR)/stage2.mlbc
SMOKE_SOURCE := bootstrap/fixtures/Hello.moi
# Committed SnBC seed (ADR-0009): the first stage runs it with `moil run-mlbc`
# instead of `moil check`/`moil build`.
SEED_IMAGE := bootstrap/seed/compiler.mlbc
SEED_HASH_FILE := bootstrap/seed/compiler.mlbc.sha256
SEED_STAGE1_IMAGE := $(BUILD_DIR)/seed-stage1.mlbc
SEED_STAGE2_IMAGE := $(BUILD_DIR)/seed-stage2.mlbc
SHA256 = $(shell command -v sha256sum > /dev/null 2>&1 && echo sha256sum || echo 'shasum -a 256')

# Root trees staged for project builds. Source discovery is recursive so
# adding a module never requires another per-file Makefile entry.
COMPILER_ROOT := bootstrap/src
LIBRARY_ROOT := bootstrap/library
# Keep the predecessor source subset separate from self-hosted contracts.
# The latter use interface clauses, closures and constructors unsupported by the seed.
SEED_LIBRARY_FILES = find $(LIBRARY_ROOT) -type f -name '*.moi' \
    \( \( -path '$(LIBRARY_ROOT)/math/*' ! -path '$(LIBRARY_ROOT)/math/*/*' \) \
    -o -path '$(LIBRARY_ROOT)/serialization/json/JsonWriter.moi' -o -path '$(LIBRARY_ROOT)/serialization/json/JsonFrame.moi' -o -path '$(LIBRARY_ROOT)/serialization/json/JsonFrameKind.moi' -o -path '$(LIBRARY_ROOT)/serialization/json/JsonString.moi' -o -path '$(LIBRARY_ROOT)/io/FileSystem.moi' \
    -o -path '$(LIBRARY_ROOT)/text/Regex.moi' -o -path '$(LIBRARY_ROOT)/text/Utf8.moi' \
    -o -path '$(LIBRARY_ROOT)/text/utf8/Utf8Decoder.moi' -o -path '$(LIBRARY_ROOT)/text/format/DecimalDigits.moi' \
    -o -name HexDigit.moi \) -print
LIBRARY_FIXTURES := LibrarySearch LibrarySorting LibraryArray LibraryHeap LibraryTree LibraryMap
ROOT_PROJECT := $(BUILD_DIR)/root-project
RESULT_PROJECTS := applications jsonReader resultMatch

.PHONY: \
	toolchain-bootstrap-check toolchain-check toolchain-native-types \
	bootstrap-cli-options bootstrap-target-cli bootstrap-native-target bootstrap-native-self-target \
	bootstrap-native-self-emit bootstrap-native-self-run \
	bootstrap-native-linux-aarch64-emit bootstrap-native-linux-aarch64-run \
	bootstrap-cli-linux-x86_64 bootstrap-cli-linux-aarch64 bootstrap-cli-linux-ci \
	bootstrap-native-linux-aarch64 bootstrap-native-linux-aarch64-ci \
	bootstrap-root-project bootstrap-toolchain-capabilities bootstrap-architecture compiler-architecture compiler-magic-numbers \
	bootstrap-check bootstrap-build bootstrap-self-host bootstrap-fixed-point \
	bootstrap-seed-stage bootstrap-seed-fixed-point bootstrap-seed-refresh \
	bootstrap-smoke bootstrap-diagnostics bootstrap-generics bootstrap-oop bootstrap-legacy-dispatch bootstrap-oop-native \
	bootstrap-type-applications bootstrap-ir-coverage bootstrap-ir-strict bootstrap-cfg-straight-line bootstrap-cfg-objects bootstrap-cfg-references \
	bootstrap-analysis-identity bootstrap-analysis-recovery bootstrap-analysis-syntax \
	bootstrap-analysis-names bootstrap-analysis-visible-at bootstrap-analysis-types \
	bootstrap-analysis-type-at bootstrap-analysis-index bootstrap-decimal-scale \
	bootstrap-decimal-divide-to-scale bootstrap-typed-cfg-unary-negation \
	bootstrap-project-source-bindings bootstrap-self-imports bootstrap-self-project-closure \
	bootstrap-image-check bootstrap-vm bootstrap-vm-image bootstrap-vm-self bootstrap-native \
	bootstrap-native-self bootstrap-library bootstrap-library-root bootstrap-project \
	bootstrap-project-listing bootstrap-regex bootstrap-meta bootstrap-concurrency \
	bootstrap-pointers bootstrap-prerelease bootstrap-reproducible \
	install-native-cli test-native-cli test-reflection-flow \
	library-architecture library-contracts library-embedded-sim library-all

# Exercise the pinned compiler from the separate moi-toolchain repository.
# The fixture covers fixed-width values, typed collections, and native method calls.
# v0.4.2 body checking is partial; this gate validates project imports and signatures.
toolchain-bootstrap-check:
	@test -n "$(MOIL_TOOLCHAIN)" || { echo "MOIL_TOOLCHAIN must point to the pinned moi-toolchain compiler"; exit 2; }
	$(MAKE) bootstrap-root-project
	$(MOIL_TOOLCHAIN) check --project --no-typecheck $(ROOT_PROJECT)

toolchain-check:
	@test -n "$(MOIL_TOOLCHAIN)" || { echo "MOIL_TOOLCHAIN must point to the pinned moi-toolchain compiler"; exit 2; }
	$(MOIL_TOOLCHAIN) check bootstrap/fixtures/ToolchainNativeTypes.moi

toolchain-native-types: toolchain-check
	@mkdir -p $(BUILD_DIR)
	$(MOIL_TOOLCHAIN) build bootstrap/fixtures/ToolchainNativeTypes.moi -o $(BUILD_DIR)/toolchain-native-types$(EXE_SUFFIX)
	@status=0; $(BUILD_DIR)/toolchain-native-types$(EXE_SUFFIX) || status=$$?; test "$$status" -eq 42

# Only the read-only lock contract from moislang/mpkg belongs in bootstrap.
# Hash the adapted files so an offline check also covers the seed headers.
MPKG_MODULES := PackageCatalog.moi PackageDigest.moi PackageLock.moi
MPKG_PINS := $(abspath bootstrap/mpkg.sha256)
.PHONY: mpkg-check mpkg-sync mpkg-compare
mpkg-check:
	@cd bootstrap/src/project && $(SHA256) -c "$(MPKG_PINS)"
	@if grep -E 'method (resolve|solve)\(' bootstrap/src/project/PackageCatalog.moi; then \
		echo "Version selection belongs to mpkg" >&2; exit 1; fi

mpkg-compare mpkg-sync:
	@test -n "$(MPKG_REPO)" || { echo "Set MPKG_REPO to a checkout of moislang/mpkg" >&2; exit 1; }
	@test "$$(git -C "$(MPKG_REPO)" rev-parse HEAD)" = "$$(cat bootstrap/mpkg.revision)" || \
		{ echo "Expected moislang/mpkg at the revision in bootstrap/mpkg.revision" >&2; exit 1; }
	@git -C "$(MPKG_REPO)" diff --exit-code HEAD -- $(MPKG_MODULES)
	@set -e; stage=$$(mktemp -d); trap 'rm -rf "$$stage"' EXIT; \
		for file in $(MPKG_MODULES); do \
			sed -f bootstrap/mpkg-adapt.sed "$(MPKG_REPO)/$$file" > "$$stage/$$file"; \
		done; \
		(cd "$$stage" && $(SHA256) -c "$(MPKG_PINS)"); \
		for file in $(MPKG_MODULES); do \
			if test "$@" = mpkg-sync; then cp "$$stage/$$file" "bootstrap/src/project/$$file"; \
			else cmp "$$stage/$$file" "bootstrap/src/project/$$file"; fi; \
		done
	@$(MAKE) mpkg-check

bootstrap-architecture: compiler-architecture

compiler-architecture: mpkg-check compiler-magic-numbers
	python3 scripts/check-compiler-architecture.py

compiler-magic-numbers:
	python3 scripts/check-compiler-magic-numbers.py --self-test

bootstrap-root-project:
	rm -rf $(ROOT_PROJECT)
	mkdir -p $(ROOT_PROJECT)/library
	@find $(COMPILER_ROOT) -type f -name '*.moi' ! -path '$(COMPILER_ROOT)/app/Main.moi' -print | sort | while IFS= read -r source; do target=$(ROOT_PROJECT)/$${source#$(COMPILER_ROOT)/}; mkdir -p "$${target%/*}"; sed -E -f bootstrap/seed/compat/imports.sed "$$source" > "$$target" || exit 1; done
	@cp $(COMPILER_ROOT)/app/Main.moi $(ROOT_PROJECT)/Main.moi
	@case "$$MOIL_BUILD_VERSION" in ''|*[!a-zA-Z0-9.-]*) echo "Invalid MOIL_BUILD_VERSION" >&2; exit 2;; esac; \
		sed "s/0\.0\.0-dev/$$MOIL_BUILD_VERSION/" $(COMPILER_ROOT)/app/CliVersion.moi > $(ROOT_PROJECT)/app/CliVersion.moi
	@cp bootstrap/seed/compat/ReadBytes.moi $(ROOT_PROJECT)/runtime/ReadBytes.moi
	@$(SEED_LIBRARY_FILES) | sort | while IFS= read -r source; do target=$(ROOT_PROJECT)/library/$${source#$(LIBRARY_ROOT)/}; mkdir -p "$${target%/*}"; sed -E -f bootstrap/seed/compat/imports.sed "$$source" > "$$target" || exit 1; done

bootstrap-toolchain-capabilities:
	mkdir -p $(BUILD_DIR)
	$(MOIL) build bootstrap/fixtures/BootstrapCapabilities.moi -o $(BUILD_DIR)/bootstrap-capabilities$(EXE_SUFFIX)
	@status=0; $(BUILD_DIR)/bootstrap-capabilities$(EXE_SUFFIX) || status=$$?; test "$$status" -eq 42 || { echo "bootstrap toolchain lacks required array/field behavior (exit $$status)"; exit 1; }

# Keep the same boundary for the bundled toolchain; executable bootstrap gates
# validate compiler bodies and behavior after the dependency graph resolves.
bootstrap-check: bootstrap-architecture bootstrap-toolchain-capabilities bootstrap-root-project
	$(MOIL) check --project --no-typecheck $(ROOT_PROJECT)

bootstrap-analysis-identity:
	$(MAKE) bootstrap-root-project BUILD_DIR=$(BUILD_DIR)/identity
	sed -E -f bootstrap/seed/compat/imports.sed bootstrap/fixtures/AnalysisIdentity.moi > $(BUILD_DIR)/identity/root-project/Main.moi
	$(MOIL) build --project $(BUILD_DIR)/identity/root-project -o $(BUILD_DIR)/identity/analysis-identity
	@output=$$($(BUILD_DIR)/identity/analysis-identity); status=$$?; test "$$status" -eq 42 && test "$$output" = "fixtures/Hello.moi"
	cp bootstrap/fixtures/AnalysisIdentityStable.moi $(BUILD_DIR)/identity/root-project/Main.moi
	$(MOIL) build --project $(BUILD_DIR)/identity/root-project -o $(BUILD_DIR)/identity/analysis-identity-stable
	@$(BUILD_DIR)/identity/analysis-identity-stable; test "$$?" -eq 42
	sed -E -f bootstrap/seed/compat/imports.sed bootstrap/fixtures/CallableTypeIdentity.moi > $(BUILD_DIR)/identity/root-project/Main.moi
	$(MOIL) build --project $(BUILD_DIR)/identity/root-project -o $(BUILD_DIR)/identity/callable-type-identity
	@$(BUILD_DIR)/identity/callable-type-identity; test "$$?" -eq 42

bootstrap-analysis-recovery:
	$(MAKE) bootstrap-root-project BUILD_DIR=$(BUILD_DIR)/analysis-recovery
	cp bootstrap/fixtures/AnalysisRecovery.moi $(BUILD_DIR)/analysis-recovery/root-project/Main.moi
	$(MOIL) build --project $(BUILD_DIR)/analysis-recovery/root-project -o $(BUILD_DIR)/analysis-recovery/analysis-recovery
	@$(BUILD_DIR)/analysis-recovery/analysis-recovery; test "$$?" -eq 42
	sed -E -f bootstrap/seed/compat/imports.sed bootstrap/fixtures/AnalysisIndependent.moi > $(BUILD_DIR)/analysis-recovery/root-project/Main.moi
	$(MOIL) build --project $(BUILD_DIR)/analysis-recovery/root-project -o $(BUILD_DIR)/analysis-recovery/analysis-independent
	@$(BUILD_DIR)/analysis-recovery/analysis-independent; test "$$?" -eq 42
	$(MAKE) bootstrap-root-project BUILD_DIR=$(BUILD_DIR)/analysis-recovery/cli
	$(MOIL) build --project $(BUILD_DIR)/analysis-recovery/cli/root-project -o $(BUILD_DIR)/analysis-recovery/cli/mois-bootstrap
	@status=0; $(BUILD_DIR)/analysis-recovery/cli/mois-bootstrap analyze bootstrap/fixtures/AnalysisLexMinimal.moi --schema-version 2 > $(BUILD_DIR)/analysis-recovery/cli/actual.json || status=$$?; test "$$status" -eq 1
	python3 scripts/test-analysis-recovery.py --compare bootstrap/fixtures/expected/AnalysisLexMinimal.schema2.json $(BUILD_DIR)/analysis-recovery/cli/actual.json
	python3 scripts/test-analysis-recovery.py $(BUILD_DIR)/analysis-recovery/cli/mois-bootstrap $(BUILD_DIR)/analysis-recovery/checks

bootstrap-analysis-syntax:
	$(MAKE) bootstrap-root-project BUILD_DIR=$(BUILD_DIR)/analysis-syntax
	$(MOIL) build --project $(BUILD_DIR)/analysis-syntax/root-project -o $(BUILD_DIR)/analysis-syntax/mois-bootstrap
	@$(BUILD_DIR)/analysis-syntax/mois-bootstrap analyze bootstrap/fixtures/AnalysisSyntaxSource.moi --schema-version 3 > $(BUILD_DIR)/analysis-syntax/source.json
	python3 scripts/test-analysis-recovery.py --compare bootstrap/fixtures/expected/AnalysisSyntaxSource.schema3.json $(BUILD_DIR)/analysis-syntax/source.json
	@$(BUILD_DIR)/analysis-syntax/mois-bootstrap analyze bootstrap/fixtures/AnalysisSyntaxMatchSource.moi --schema-version 3 > $(BUILD_DIR)/analysis-syntax/match.json
	python3 scripts/test-analysis-recovery.py --compare bootstrap/fixtures/expected/AnalysisSyntaxMatchSource.schema3.json $(BUILD_DIR)/analysis-syntax/match.json
	@status=0; $(BUILD_DIR)/analysis-syntax/mois-bootstrap analyze bootstrap/fixtures/AnalysisSyntaxIncompleteSource.moi --schema-version 3 > $(BUILD_DIR)/analysis-syntax/incomplete.json || status=$$?; test "$$status" -eq 1
	python3 scripts/test-analysis-recovery.py --compare bootstrap/fixtures/expected/AnalysisSyntaxIncompleteSource.schema3.json $(BUILD_DIR)/analysis-syntax/incomplete.json
	python3 scripts/test-analysis-recovery.py $(BUILD_DIR)/analysis-syntax/mois-bootstrap $(BUILD_DIR)/analysis-syntax/checks

bootstrap-analysis-names:
	sh scripts/test-analysis-names.sh $(MOIL) $(BUILD_DIR)/analysis-names

bootstrap-analysis-visible-at:
	sh scripts/test-analysis-visible-at.sh $(MOIL) $(BUILD_DIR)/analysis-visible-at

bootstrap-analysis-types:
	sh scripts/test-analysis-types.sh $(MOIL) $(BUILD_DIR)/analysis-types

bootstrap-analysis-type-at:
	sh scripts/test-analysis-type-at.sh $(MOIL) $(BUILD_DIR)/analysis-type-at

bootstrap-analysis-index:
	sh scripts/test-analysis-index.sh $(MOIL) $(BUILD_DIR)/analysis-index

bootstrap-decimal-scale:
	$(MAKE) bootstrap-root-project BUILD_DIR=$(BUILD_DIR)/decimal-scale
	cp bootstrap/fixtures/DecimalScale.moi $(BUILD_DIR)/decimal-scale/root-project/Main.moi
	$(MOIL) build --project $(BUILD_DIR)/decimal-scale/root-project -o $(BUILD_DIR)/decimal-scale/decimal-scale
	@status=0; $(BUILD_DIR)/decimal-scale/decimal-scale || status=$$?; test "$$status" -eq 42

bootstrap-decimal-divide-to-scale:
	sh scripts/test-decimal-divide-to-scale.sh $(MOIL) $(BUILD_DIR)/decimal-divide-to-scale

bootstrap-typed-cfg-unary-negation: bootstrap-build
	sh scripts/test-typed-cfg-unary-negation.sh $(COMPILER_BUNDLE) $(MOIL) $(BUILD_DIR)/typed-cfg-unary-negation

bootstrap-project-source-bindings:
	sh scripts/test-project-source-bindings.sh $(MOIL) $(BUILD_DIR)/project-source-bindings

# Select the host independently from the requested cross-compilation target.
# The seed scheduler cannot guarantee progress for mutually waiting tasks.
ifneq ($(WINDOWS_HOST),)
BOOTSTRAP_HOST :=
else
BOOTSTRAP_HOST := $(HOST_SYSTEM)-$(shell uname -m)
endif
ifeq ($(BOOTSTRAP_HOST),Darwin-arm64)
BOOTSTRAP_TRIPLE := aarch64-apple-darwin
else ifeq ($(BOOTSTRAP_HOST),Linux-aarch64)
BOOTSTRAP_TRIPLE := aarch64-unknown-linux-gnu
endif

# The predecessor lacks the in-memory host conversions. Give its process
# an exclusive directory and remove the bridge even when compilation fails.
PRIVATE_SEED = seedDir=$$(mktemp -d "$(abspath $(BUILD_DIR))/seed.XXXXXX") || exit 1; \
	trap 'rm -rf "$$seedDir"' EXIT; TEMP="$$seedDir"

bootstrap-build: bootstrap-check
	mkdir -p $(BUILD_DIR)
ifdef BOOTSTRAP_TRIPLE
	$(MOIL) build --project $(ROOT_PROJECT) -o $(BUILD_DIR)/bootstrap-seed
	printf 'package mois.compiler\nimport moilang.library.io.Console\nimport moilang.library.runtime.Runtime\n\n' > $(BUILD_DIR)/bootstrap-host.moi
	@for source in $(NATIVE_COMPILER_SOURCES); do sed '/^package /d; /^import /d' $$source >> $(BUILD_DIR)/bootstrap-host.moi; done
	$(PRIVATE_SEED) MOIS_NATIVE_SELF_BUILD=1 $(BUILD_DIR)/bootstrap-seed $(BUILD_DIR)/bootstrap-host.moi $(BUILD_DIR)/bootstrap-host.s --target $(BOOTSTRAP_TRIPLE)
ifeq ($(BOOTSTRAP_HOST),Darwin-arm64)
	@fixture=bootstrap-host; $(NATIVE_LINK)
else
	as $(BUILD_DIR)/bootstrap-host.s -o $(BUILD_DIR)/bootstrap-host.o
	ld -static -e _start $(BUILD_DIR)/bootstrap-host.o -o $(BUILD_DIR)/bootstrap-host.native
endif
	mv $(BUILD_DIR)/bootstrap-host.native $(COMPILER_BUNDLE)
else
	MOIS_BUILD_WINDOWS_SEED=1 $(MOIL) build --project $(ROOT_PROJECT) -o $(COMPILER_BUNDLE)
endif

bootstrap-self-host: bootstrap-build
	SNL_OUTPUT=$(STAGE1_IMAGE) $(COMPILER_BUNDLE) --self-build

bootstrap-self-imports: bootstrap-build
	sh scripts/test-self-imports.sh $(COMPILER_BUNDLE) $(BUILD_DIR)

bootstrap-self-project-closure: bootstrap-build
	sh scripts/test-self-project-closure.sh $(COMPILER_BUNDLE) $(BUILD_DIR) $(MOIL)

bootstrap-fixed-point: bootstrap-self-host
	$(PRIVATE_SEED) MOIL_SELF_BUILD=1 SNL_OUTPUT=$(STAGE2_IMAGE) $(MOIL) run-mlbc $(STAGE1_IMAGE)
	cmp $(STAGE1_IMAGE) $(STAGE2_IMAGE)

# ADR-0009 slice 1: the committed seed image, run by `moil run-mlbc` only,
# compiles the current sources (stage 1); stage 1 compiles them again
# (stage 2). Neither `moil check` nor `moil build` is involved in this chain.
bootstrap-seed-stage:
	mkdir -p $(BUILD_DIR)
	$(SHA256) -c $(SEED_HASH_FILE)
	$(PRIVATE_SEED) MOIL_SELF_BUILD=1 SNL_OUTPUT=$(SEED_STAGE1_IMAGE) $(MOIL) run-mlbc $(SEED_IMAGE)
	$(PRIVATE_SEED) MOIL_SELF_BUILD=1 SNL_OUTPUT=$(SEED_STAGE2_IMAGE) $(MOIL) run-mlbc $(SEED_STAGE1_IMAGE)

# Fixed point of the seed chain, plus a differential against the transitional
# `moil build` path: both roots must produce the same stage-1 image.
bootstrap-seed-fixed-point: bootstrap-seed-stage bootstrap-self-host
	cmp $(SEED_STAGE1_IMAGE) $(SEED_STAGE2_IMAGE)
	cmp $(SEED_STAGE1_IMAGE) $(STAGE1_IMAGE)
	@echo "seed fixed point ok: $$($(SHA256) $(SEED_STAGE1_IMAGE))"

# Replace the seed with the fixed-point image of the transitional `moil build`
# path and record its hash. Needed only when the current seed can no longer
# compile the sources (growth rule, ADR-0001); record the refresh in
# docs/roadmap/evidence.md and bootstrap/seed/README.md.
bootstrap-seed-refresh: bootstrap-fixed-point
	cp $(STAGE1_IMAGE) $(SEED_IMAGE)
	$(SHA256) $(SEED_IMAGE) > $(SEED_HASH_FILE)
	cat $(SEED_HASH_FILE)

bootstrap-smoke: bootstrap-build
	$(COMPILER_BUNDLE) $(SMOKE_SOURCE) $(BUILD_DIR)/hello.mlbc
	@output=$$( $(MOIL) run-mlbc $(BUILD_DIR)/hello.mlbc) && test "$$(printf '%s' "$$output" | tr -d '\r')" = "mois bootstrap ok"

# Project resolution (SPEC-0003). Keep the portable checks usable on seed-only hosts.
bootstrap-project: bootstrap-build
	@fixture=bootstrap/fixtures/projects/invalid/split; status=0; \
		$(COMPILER_BUNDLE) run $$fixture/Main.moi > $(BUILD_DIR)/split-source.txt || status=$$?; \
		test "$$status" -eq 1 && grep -Fq 'MOISL2001' $(BUILD_DIR)/split-source.txt && \
		tr -d '\r' < $(BUILD_DIR)/split-source.txt | grep -Fqx "note: source span 38..38 in $$fixture/left/Item.moi"
	sh scripts/test-projects.sh portable $(COMPILER_BUNDLE) $(BUILD_DIR)
	sh scripts/test-locked-packages.sh "$(COMPILER_BUNDLE)"
	bash scripts/test-host-apis.sh "$(COMPILER_BUNDLE)"
	@for fixture in $(RESULT_PROJECTS); do \
		status=0; $(COMPILER_BUNDLE) run bootstrap/fixtures/projects/$$fixture/Main.moi || status=$$?; \
		test "$$status" -eq 42 || { echo "$$fixture: expected exit 42, got $$status"; exit 1; }; \
		echo "Result project ok: $$fixture (exit $$status)"; \
	done
	@status=0; $(COMPILER_BUNDLE) run bootstrap/fixtures/projects/invalid/non-exhaustive-result/Main.moi > $(BUILD_DIR)/non-exhaustive-result.txt || status=$$?; \
	test "$$status" -eq 1 && grep -Fq 'error[MOISL4041]: non-exhaustive match on Result' $(BUILD_DIR)/non-exhaustive-result.txt

PROJECT_COMPILER ?= $(LINUX_AARCH64_DIR)/snl
bootstrap-project-listing:
	sh scripts/test-projects.sh listing $(PROJECT_COMPILER) $(BUILD_DIR)

# OOP contracts: interface implementations are checked statically and calls
# through interface values dispatch to the concrete method in the Mois VM.
bootstrap-legacy-dispatch: bootstrap-build
	@set -e; for fixture in InterfaceDispatch TraitDispatch BoundForward MultiBound TypedCfgReferences; do \
		image="$(BUILD_DIR)/$$fixture.legacy.mlbc"; \
		$(COMPILER_BUNDLE) --legacy-mlbc bootstrap/fixtures/$$fixture.moi "$$image"; \
		case "$$fixture" in InterfaceDispatch|TraitDispatch) expected=86 ;; *) expected=42 ;; esac; \
		status=0; $(MOIL) run-mlbc "$$image" || status=$$?; test "$$status" = "$$expected"; \
		status=0; $(COMPILER_BUNDLE) "$$image" run || status=$$?; test "$$status" = "$$expected"; \
		echo "legacy dispatch ok: $$fixture (exit $$status)"; \
	done

bootstrap-oop: bootstrap-build bootstrap-legacy-dispatch
	$(COMPILER_BUNDLE) bootstrap/fixtures/InterfaceDispatch.moi $(BUILD_DIR)/InterfaceDispatch.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/InterfaceDispatch.mlbc run; test "$$?" -eq 86
	$(COMPILER_BUNDLE) bootstrap/fixtures/TraitDispatch.moi $(BUILD_DIR)/TraitDispatch.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/TraitDispatch.mlbc run; test "$$?" -eq 86
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InterfaceMissingMethod.moi $(BUILD_DIR)/InterfaceMissingMethod.mlbc > $(BUILD_DIR)/interface-missing.txt; then echo "expected missing interface method"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/interface-missing.txt | grep -Fqx "error[MOISL4012]: type does not satisfy declared contract at line 7, span 115..136"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InterfaceWrongSignature.moi $(BUILD_DIR)/InterfaceWrongSignature.mlbc > $(BUILD_DIR)/interface-signature.txt; then echo "expected interface signature mismatch"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/interface-signature.txt | grep -Fqx "error[MOISL4012]: type does not satisfy declared contract at line 7, span 124..145"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/TraitMissingMethod.moi $(BUILD_DIR)/TraitMissingMethod.mlbc > $(BUILD_DIR)/trait-missing.txt; then echo "expected missing trait method"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/trait-missing.txt | grep -Fqx "error[MOISL4012]: type does not satisfy declared contract at line 4, span 68..72"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/TraitWrongArity.moi $(BUILD_DIR)/TraitWrongArity.mlbc > $(BUILD_DIR)/trait-arity.txt; then echo "expected trait arity mismatch"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/trait-arity.txt | grep -Fqx "error[MOISL4012]: type does not satisfy declared contract at line 4, span 68..72"

# Native interface and trait calls use a type-id indexed dispatch table.
bootstrap-oop-native: bootstrap-build
	@for fixture in InterfaceDispatch TraitDispatch; do \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.s native || exit 1; \
		as -arch arm64 $(BUILD_DIR)/$$fixture.s -o $(BUILD_DIR)/$$fixture.o || exit 1; \
		ld -arch arm64 -platform_version macos $(SDK_VERSION) $(SDK_VERSION) -syslibroot $(SDK_PATH) -lSystem -e _main $(BUILD_DIR)/$$fixture.o -o $(BUILD_DIR)/$$fixture.native || exit 1; \
		$(BUILD_DIR)/$$fixture.native; status=$$?; test "$$status" -eq 86 || { echo "$$fixture: expected exit 86, got $$status"; exit 1; }; \
		echo "native oop dispatch ok: $$fixture (exit $$status)"; \
	done

bootstrap-type-applications: bootstrap-build
	@set -e; fixture=bootstrap/fixtures/InvalidRepeatedBounds.moi; \
	dir=$$(mktemp -d "$(BUILD_DIR)/bounds.XXXXXX"); \
	status=0; $(COMPILER_BUNDLE) $$fixture $$dir/result.mlbc > $$dir/error || status=$$?; \
	test "$$status" = 1 && test ! -e $$dir/result.mlbc || exit 1; \
	grep -Fx 'error[MOISL4016]: type argument does not satisfy trait bound at line 6, span 147..154' $$dir/error; \
	status=0; $(COMPILER_BUNDLE) build $$fixture -o $$dir/project.mlbc > $$dir/project || status=$$?; \
	test "$$status" = 1 && test ! -e $$dir/project.mlbc || exit 1; \
	grep -F 'note: source span 147..154 in ' $$dir/project; \
	status=0; $(COMPILER_BUNDLE) $$fixture $$dir/result.s native > $$dir/native || status=$$?; \
	test "$$status" = 1 && test ! -e $$dir/result.s || exit 1; \
	grep -F 'error[MOISL4016]: type argument does not satisfy trait bound at line 6, span 147..154' $$dir/native; \
	for schema in 2 3; do \
		status=0; $(COMPILER_BUNDLE) analyze $$fixture --schema-version $$schema > $$dir/analysis.json || status=$$?; \
		test "$$status" = 1; \
		grep -Fq '"diagnostics":[{"code":4016,"severity":1,"message":"type argument does not satisfy trait bound","start":147,"end":154,"line":6},{"code":4016,"severity":1,"message":"type argument does not satisfy trait bound","start":166,"end":173,"line":6}]' $$dir/analysis.json; \
	done

# Measure every accepted standalone fixture, including new files.
bootstrap-ir-coverage: bootstrap-build
	@set -e; for source in bootstrap/fixtures/*.moi; do \
		status=0; result=$$($(COMPILER_BUNDLE) --ir-coverage "$$source") || status=$$?; \
		case "$$status" in \
			0|1) printf '%s\n' "$$result" | grep '^warning\[' >&2 || true; \
				metrics=$$(printf '%s\n' "$$result" | grep -v '^warning\['); \
				printf '%s %s %s\n' "$$(basename "$$source" .moi)" "$$status" "$$metrics" ;; \
			2) continue ;; \
			*) echo "unexpected exit $$status for $$source" >&2; exit 1 ;; \
		esac; \
	done > $(BUILD_DIR)/ir-coverage.raw
	LC_ALL=C sort $(BUILD_DIR)/ir-coverage.raw > $(BUILD_DIR)/ir-coverage.txt
	diff -u bootstrap/fixtures/expected/ir-coverage.txt $(BUILD_DIR)/ir-coverage.txt
	@status=0; $(COMPILER_BUNDLE) --ir-coverage bootstrap/fixtures/InvalidRepeatedBounds.moi > $(BUILD_DIR)/ir-rejected.txt || status=$$?; test "$$status" = 2
	grep -F 'error[MOISL4016]' $(BUILD_DIR)/ir-rejected.txt

bootstrap-ir-strict: bootstrap-ir-coverage
	@awk '$$2 != 0 || $$(NF-1) != "direct=0" { print; failed = 1 } END { exit failed }' $(BUILD_DIR)/ir-coverage.txt

bootstrap-cfg-straight-line: bootstrap-build
	@set -e; dir=$$(mktemp -d "$(BUILD_DIR)/linear.XXXXXX"); \
	source=bootstrap/fixtures/TypedCfgStraightLine.moi; \
	coverage=$$($(COMPILER_BUNDLE) --ir-coverage $$source); \
	test "$$coverage" = "cfg=4 restricted=0 direct=0 firstDirectStart=-1"; \
	$(COMPILER_BUNDLE) $$source $$dir/program.mlbc; \
	status=0; $(COMPILER_BUNDLE) $$dir/program.mlbc run || status=$$?; test "$$status" = 42; \
	status=0; $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidCfgBooleanReturn.moi $$dir/bad.mlbc > $$dir/error || status=$$?; \
	test "$$status" = 1 && test ! -e $$dir/bad.mlbc || exit 1; \
	grep -Fqx "error[MOISL4011]: returned type does not match the function's declared return type at line 4, span 64..65" $$dir/error

bootstrap-cfg-objects: bootstrap-build
	@set -e; dir=$$(mktemp -d "$(BUILD_DIR)/objects.XXXXXX"); \
	source=bootstrap/fixtures/TypedCfgObjects.moi; \
	coverage=$$($(COMPILER_BUNDLE) --ir-coverage $$source); \
	test "$$coverage" = "cfg=5 restricted=0 direct=0 firstDirectStart=-1"; \
	$(COMPILER_BUNDLE) $$source $$dir/program.mlbc; \
	status=0; $(COMPILER_BUNDLE) $$dir/program.mlbc run || status=$$?; test "$$status" = 42; \
	status=0; $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidCfgPrivateField.moi $$dir/bad.mlbc > $$dir/error || status=$$?; \
	test "$$status" = 1 && test ! -e $$dir/bad.mlbc || exit 1; \
	grep -Fqx 'error[MOISL4023]: member is private to its declaring type at line 10, span 180..185' $$dir/error

bootstrap-cfg-references: bootstrap-build
	@set -e; dir=$$(mktemp -d "$(BUILD_DIR)/references.XXXXXX"); \
	for fixture in TypedCfgReferences TypedCfgGenericConstructor; do \
		source=bootstrap/fixtures/$$fixture.moi; \
		coverage=$$($(COMPILER_BUNDLE) --ir-coverage $$source); \
		case "$$fixture" in TypedCfgReferences) count=5 ;; *) count=4 ;; esac; \
		test "$$coverage" = "cfg=$$count restricted=0 direct=0 firstDirectStart=-1"; \
		$(COMPILER_BUNDLE) $$source $$dir/$$fixture.mlbc; \
		status=0; $(COMPILER_BUNDLE) $$dir/$$fixture.mlbc run || status=$$?; test "$$status" = 42; \
	done; \
	for fixture in InvalidCfgGenericWrite InvalidCfgContract InvalidGenericIndexedReceiver; do \
		status=0; $(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $$dir/$$fixture.mlbc > $$dir/$$fixture.txt || status=$$?; \
		test "$$status" = 1 && test ! -e $$dir/$$fixture.mlbc || exit 1; \
	done; \
	grep -Fqx 'error[MOISL4003]: assignment type does not match field at line 9, span 126..127' $$dir/InvalidCfgGenericWrite.txt; \
	grep -Fqx 'error[MOISL4007]: argument type does not match parameter at line 10, span 204..205' $$dir/InvalidGenericIndexedReceiver.txt; \
	grep -Fqx 'error[MOISL4007]: argument type does not match parameter at line 7, span 218..219' $$dir/InvalidCfgContract.txt

bootstrap-diagnostics: bootstrap-build bootstrap-type-applications bootstrap-ir-coverage bootstrap-cfg-straight-line bootstrap-cfg-objects bootstrap-cfg-references
	@for invalid in Empty Unclosed Type; do \
		source=bootstrap/fixtures/InvalidInterpolation$$invalid.moi; \
		status=0; $(COMPILER_BUNDLE) "$$source" $(BUILD_DIR)/invalid.mlbc > $(BUILD_DIR)/invalid$$invalid.txt || status=$$?; \
		test "$$status" -eq 1 || exit 1; \
		status=0; $(COMPILER_BUNDLE) analyze "$$source" --schema-version 2 > $(BUILD_DIR)/invalid$$invalid.json || status=$$?; \
		test "$$status" -eq 1 || exit 1; \
		python3 -c 'import json,sys; errors=json.load(sys.stdin)["diagnostics"]; expected=(4024,64,65) if sys.argv[1]=="Type" else (1002,62,64); sys.exit([(e["code"],e["start"],e["end"]) for e in errors] != [expected])' "$$invalid" < $(BUILD_DIR)/invalid$$invalid.json || exit 1; \
	done
	@for invalid in Empty Unclosed; do tr -d '\r' < $(BUILD_DIR)/invalid$$invalid.txt | grep -Fqx "error[MOISL1002]: invalid string interpolation at line 4, span 62..64" || exit 1; done
	tr -d '\r' < $(BUILD_DIR)/invalidType.txt | grep -Fqx "error[MOISL4024]: interpolation requires a string, integer or boolean at line 4, span 64..65"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidPulsarCapture.moi $(BUILD_DIR)/invalidCapture.mlbc > $(BUILD_DIR)/invalidCapture.txt; then exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/invalidCapture.txt | grep -Fqx "error[MOISL5003]: cannot prove pulsar capture is isolated at line 9, span 147..150"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidPulsarAddress.moi $(BUILD_DIR)/invalidAddress.s native > $(BUILD_DIR)/invalidAddress.txt; then exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/invalidAddress.txt | grep -Fqx "error[MOISL5004]: direct native runtime access bypasses memory isolation at line 4, span 68..73"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidUninitializedBinding.moi $(BUILD_DIR)/invalidUninitializedBinding.mlbc > $(BUILD_DIR)/uninitialized-binding-error.txt; then echo "expected missing binding type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/uninitialized-binding-error.txt | grep -Fqx "error[MOISL4015]: binding requires a type or initializer at line 4, span 54..55"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidLex.moi $(BUILD_DIR)/invalidLex.mlbc > $(BUILD_DIR)/lexical-error.txt; then echo "expected lexical failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/lexical-error.txt | grep -Fqx "error[MOISL1001]: lexical error at line 4, span 46..58"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidParse.moi $(BUILD_DIR)/invalidParse.mlbc > $(BUILD_DIR)/parse-error.txt; then echo "expected parse failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/parse-error.txt | grep -Fqx "error[MOISL2001]: expected '}' at line 5, span 59..59"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidRuntimeArity.moi $(BUILD_DIR)/invalidRuntimeArity.mlbc > $(BUILD_DIR)/runtime-arity-error.txt; then echo "expected runtime arity failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/runtime-arity-error.txt | grep -Fqx "error[MOISL3001]: unsupported construct or invalid lowering at line 6, function #0"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidStaticCall.moi $(BUILD_DIR)/invalidStaticCall.mlbc > $(BUILD_DIR)/static-call-error.txt; then echo "expected static call failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/static-call-error.txt | grep -Fqx "error[MOISL3001]: unsupported construct or invalid lowering at line 14, function #1"
	$(COMPILER_BUNDLE) bootstrap/fixtures/TypedLet.moi $(BUILD_DIR)/typedLet.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/typedLet.mlbc run; test "$$?" -eq 42
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidTypedLet.moi $(BUILD_DIR)/invalidTypedLet.mlbc > $(BUILD_DIR)/typed-let-error.txt; then echo "expected typed let mismatch"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/typed-let-error.txt | grep -Fqx "error[MOISL4001]: annotation type does not match initializer at line 4, span 54..55"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidTypedAssignment.moi $(BUILD_DIR)/invalidTypedAssignment.mlbc > $(BUILD_DIR)/typed-assignment-error.txt; then echo "expected typed assignment mismatch"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/typed-assignment-error.txt | grep -Fqx "error[MOISL4002]: assignment type does not match local binding at line 5, span 70..71"
	$(COMPILER_BUNDLE) bootstrap/fixtures/FieldAssignment.moi $(BUILD_DIR)/fieldAssignment.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/fieldAssignment.mlbc run; test "$$?" -eq 42
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidFieldAssignment.moi $(BUILD_DIR)/invalidFieldAssignment.mlbc > $(BUILD_DIR)/field-assignment-error.txt; then echo "expected field assignment mismatch"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/field-assignment-error.txt | grep -Fqx "error[MOISL4003]: assignment type does not match field at line 9, span 129..130"
	$(COMPILER_BUNDLE) bootstrap/fixtures/MatchExhaustive.moi $(BUILD_DIR)/matchExhaustive.mlbc
	@$(MOIL) run-mlbc $(BUILD_DIR)/matchExhaustive.mlbc; test "$$?" -eq 42
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidMatchExpression.moi $(BUILD_DIR)/invalidMatchExpression.mlbc > $(BUILD_DIR)/match-expression-error.txt; then echo "expected non-exhaustive match"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/match-expression-error.txt | grep -Fqx 'error[MOISL4004]: non-exhaustive match on `Signal`: missing variant `Wait` at line 11, span 130..135'
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidMatchStatement.moi $(BUILD_DIR)/invalidMatchStatement.mlbc > $(BUILD_DIR)/match-statement-error.txt; then echo "expected non-exhaustive match"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/match-statement-error.txt | grep -Fqx 'error[MOISL4004]: non-exhaustive match on `Signal`: missing variant `Go` at line 12, span 144..149'
	$(COMPILER_BUNDLE) bootstrap/fixtures/ImmutableBindings.moi $(BUILD_DIR)/immutableBindings.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/immutableBindings.mlbc run; test "$$?" -eq 42
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidImmutableLet.moi $(BUILD_DIR)/invalidImmutableLet.mlbc > $(BUILD_DIR)/immutable-let-error.txt; then echo "expected immutable binding failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/immutable-let-error.txt | grep -Fqx "error[MOISL4005]: cannot assign to immutable binding at line 5, span 68..69"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidImmutableParam.moi $(BUILD_DIR)/invalidImmutableParam.mlbc > $(BUILD_DIR)/immutable-param-error.txt; then echo "expected immutable parameter failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/immutable-param-error.txt | grep -Fqx "error[MOISL4005]: cannot assign to immutable binding at line 4, span 60..61"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidImmutableFor.moi $(BUILD_DIR)/invalidImmutableFor.mlbc > $(BUILD_DIR)/immutable-for-error.txt; then echo "expected immutable for binding failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/immutable-for-error.txt | grep -Fqx "error[MOISL4005]: cannot assign to immutable binding at line 6, span 97..98"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidCallArity.moi $(BUILD_DIR)/invalidCallArity.mlbc > $(BUILD_DIR)/call-arity-error.txt; then echo "expected arity failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/call-arity-error.txt | grep -Fqx "error[MOISL4006]: expected 2 argument(s), found 1 at line 8, span 123..124"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidMethodArity.moi $(BUILD_DIR)/invalidMethodArity.mlbc > $(BUILD_DIR)/method-arity-error.txt; then echo "expected arity failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/method-arity-error.txt | grep -Fqx "error[MOISL4006]: expected 1 argument(s), found 2 at line 13, span 232..233"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidConstructorArity.moi $(BUILD_DIR)/invalidConstructorArity.mlbc > $(BUILD_DIR)/constructor-arity-error.txt; then echo "expected arity failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/constructor-arity-error.txt | grep -Fqx "error[MOISL4006]: expected 2 argument(s), found 3 at line 9, span 109..110"
	$(COMPILER_BUNDLE) bootstrap/fixtures/ArgTypes.moi $(BUILD_DIR)/argTypes.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/argTypes.mlbc run; test "$$?" -eq 42
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidArgType.moi $(BUILD_DIR)/invalidArgType.mlbc > $(BUILD_DIR)/arg-type-error.txt; then echo "expected argument type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/arg-type-error.txt | grep -Fqx "error[MOISL4007]: argument type does not match parameter at line 8, span 119..120"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidConstructorType.moi $(BUILD_DIR)/invalidConstructorType.mlbc > $(BUILD_DIR)/constructor-type-error.txt; then echo "expected constructor type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/constructor-type-error.txt | grep -Fqx "error[MOISL4007]: argument type does not match parameter at line 8, span 98..99"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidMethodArgType.moi $(BUILD_DIR)/invalidMethodArgType.mlbc > $(BUILD_DIR)/method-arg-type-error.txt; then echo "expected method argument type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/method-arg-type-error.txt | grep -Fqx "error[MOISL4007]: argument type does not match parameter at line 13, span 236..237"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidPushType.moi $(BUILD_DIR)/invalidPushType.mlbc > $(BUILD_DIR)/push-type-error.txt; then echo "expected push type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/push-type-error.txt | grep -Fqx "error[MOISL4007]: argument type does not match parameter at line 5, span 81..82"
	$(COMPILER_BUNDLE) bootstrap/fixtures/Hello.moi $(BUILD_DIR)/hello.s native
	test -s $(BUILD_DIR)/hello.s
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidArgType.moi $(BUILD_DIR)/invalidArgType.s native > $(BUILD_DIR)/arg-type-native-error.txt; then echo "expected argument type failure in native mode"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/arg-type-native-error.txt | grep -Fqx "error[MOISL4007]: argument type does not match parameter at line 8, span 119..120"
	$(COMPILER_BUNDLE) bootstrap/fixtures/OperatorTypes.moi $(BUILD_DIR)/operatorTypes.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/operatorTypes.mlbc run; test "$$?" -eq 42
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidBinaryType.moi $(BUILD_DIR)/invalidBinaryType.mlbc > $(BUILD_DIR)/binary-type-error.txt; then echo "expected binary operator type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/binary-type-error.txt | grep -Fqx "error[MOISL4008]: operator cannot be applied to these operand types at line 6, span 107..108"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidCompareType.moi $(BUILD_DIR)/invalidCompareType.mlbc > $(BUILD_DIR)/compare-type-error.txt; then echo "expected comparison type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/compare-type-error.txt | grep -Fqx "error[MOISL4008]: operator cannot be applied to these operand types at line 5, span 79..80"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidStringOrder.moi $(BUILD_DIR)/invalidStringOrder.mlbc > $(BUILD_DIR)/string-order-error.txt; then echo "expected string ordering type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/string-order-error.txt | grep -Fqx "error[MOISL4008]: operator cannot be applied to these operand types at line 4, span 57..58"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidBoolOrder.moi $(BUILD_DIR)/invalidBoolOrder.mlbc > $(BUILD_DIR)/bool-order-error.txt; then echo "expected bool ordering type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/bool-order-error.txt | grep -Fqx "error[MOISL4008]: operator cannot be applied to these operand types at line 4, span 58..59"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidUnaryNeg.moi $(BUILD_DIR)/invalidUnaryNeg.mlbc > $(BUILD_DIR)/unary-neg-error.txt; then echo "expected unary type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/unary-neg-error.txt | grep -Fqx "error[MOISL4009]: invalid operand type for unary operator at line 5, span 81..82"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidUnaryNot.moi $(BUILD_DIR)/invalidUnaryNot.mlbc > $(BUILD_DIR)/unary-not-error.txt; then echo "expected unary type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/unary-not-error.txt | grep -Fqx "error[MOISL4009]: invalid operand type for unary operator at line 5, span 72..73"
	$(COMPILER_BUNDLE) bootstrap/fixtures/UnaryMethod.moi $(BUILD_DIR)/unaryMethod.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/unaryMethod.mlbc run; test "$$?" -eq 42
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidUnaryMethod.moi $(BUILD_DIR)/invalidUnaryMethod.mlbc > $(BUILD_DIR)/unary-method-error.txt; then echo "expected method result type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/unary-method-error.txt | grep -Fqx "error[MOISL4009]: invalid operand type for unary operator at line 9, span 144..145"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidIndexType.moi $(BUILD_DIR)/invalidIndexType.mlbc > $(BUILD_DIR)/index-type-error.txt; then echo "expected index type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/index-type-error.txt | grep -Fqx "error[MOISL4009]: index must be an integer type at line 5, span 79..80"
	$(COMPILER_BUNDLE) bootstrap/fixtures/BoolConditions.moi $(BUILD_DIR)/boolConditions.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/boolConditions.mlbc run; test "$$?" -eq 42
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidIfCondition.moi $(BUILD_DIR)/invalidIfCondition.mlbc > $(BUILD_DIR)/if-condition-error.txt; then echo "expected non-bool if condition"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/if-condition-error.txt | grep -Fqx "error[MOISL4010]: condition must be bool at line 5, span 72..73"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidWhileCondition.moi $(BUILD_DIR)/invalidWhileCondition.mlbc > $(BUILD_DIR)/while-condition-error.txt; then echo "expected non-bool while condition"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/while-condition-error.txt | grep -Fqx "error[MOISL4010]: condition must be bool at line 5, span 75..76"
	$(COMPILER_BUNDLE) bootstrap/fixtures/ReturnTypes.moi $(BUILD_DIR)/returnTypes.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/returnTypes.mlbc run; test "$$?" -eq 42
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidReturnType.moi $(BUILD_DIR)/invalidReturnType.mlbc > $(BUILD_DIR)/return-type-error.txt; then echo "expected return type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/return-type-error.txt | grep -Fqx "error[MOISL4011]: returned type does not match the function's declared return type at line 4, span 50..51"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidReturnInVoid.moi $(BUILD_DIR)/invalidReturnInVoid.mlbc > $(BUILD_DIR)/return-void-error.txt; then echo "expected void return type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/return-void-error.txt | grep -Fqx "error[MOISL4011]: returned type does not match the function's declared return type at line 4, span 51..52"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidBareReturn.moi $(BUILD_DIR)/invalidBareReturn.mlbc > $(BUILD_DIR)/bare-return-error.txt; then echo "expected bare return type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/bare-return-error.txt | grep -Fqx "error[MOISL4011]: returned type does not match the function's declared return type at line 4, span 50..51"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidMethodReturnType.moi $(BUILD_DIR)/invalidMethodReturnType.mlbc > $(BUILD_DIR)/method-return-error.txt; then echo "expected method return type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/method-return-error.txt | grep -Fqx "error[MOISL4011]: returned type does not match the function's declared return type at line 5, span 79..80"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidMissingReturn.moi $(BUILD_DIR)/invalidMissingReturn.mlbc > $(BUILD_DIR)/missing-return-error.txt; then echo "expected missing return failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/missing-return-error.txt | grep -Fqx "error[MOISL4019]: function may finish without returning a value at line 3, span 32..38"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidCallResultType.moi $(BUILD_DIR)/invalidCallResultType.mlbc > $(BUILD_DIR)/call-result-error.txt; then echo "expected call result type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/call-result-error.txt | grep -Fqx "error[MOISL4001]: annotation type does not match initializer at line 8, span 94..95"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidMatchCall.moi $(BUILD_DIR)/invalidMatchCall.mlbc > $(BUILD_DIR)/match-call-error.txt; then echo "expected non-exhaustive match on a call"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/match-call-error.txt | grep -Fqx 'error[MOISL4004]: non-exhaustive match on `Signal`: missing variant `Wait` at line 14, span 150..155'
	$(COMPILER_BUNDLE) bootstrap/fixtures/MoveSemantics.moi $(BUILD_DIR)/moveSemantics.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/moveSemantics.mlbc run; test "$$?" -eq 11
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidUseAfterMove.moi $(BUILD_DIR)/invalidUseAfterMove.mlbc > $(BUILD_DIR)/use-after-move-error.txt; then echo "expected use after move"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/use-after-move-error.txt | grep -Fqx "error[MOISL5001]: use of a moved value at line 6, span 93..94"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidConditionalMove.moi $(BUILD_DIR)/invalidConditionalMove.mlbc > $(BUILD_DIR)/conditional-move-error.txt; then echo "expected use after conditional move"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/conditional-move-error.txt | grep -Fqx "error[MOISL5001]: use of a moved value at line 8, span 119..120"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidFieldMove.moi $(BUILD_DIR)/invalidFieldMove.mlbc > $(BUILD_DIR)/field-move-error.txt; then echo "expected field move"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/field-move-error.txt | grep -Fqx "error[MOISL5002]: cannot move a value out of a field or array element at line 9, span 156..157"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidElementMove.moi $(BUILD_DIR)/invalidElementMove.mlbc > $(BUILD_DIR)/element-move-error.txt; then echo "expected element move"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/element-move-error.txt | grep -Fqx "error[MOISL5002]: cannot move a value out of a field or array element at line 9, span 163..164"
	$(COMPILER_BUNDLE) bootstrap/fixtures/VmArrayPop.moi $(BUILD_DIR)/vmArrayPop.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/vmArrayPop.mlbc run; test "$$?" -eq 42
	$(COMPILER_BUNDLE) bootstrap/fixtures/VmArrayPopEmpty.moi $(BUILD_DIR)/vmArrayPopEmpty.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/vmArrayPopEmpty.mlbc run > $(BUILD_DIR)/vmArrayPopEmpty.txt; test "$$?" -eq 70
	tr '\r' '\n' < $(BUILD_DIR)/vmArrayPopEmpty.txt | grep -Fqx "runtime error: pop from empty array"
	$(COMPILER_BUNDLE) bootstrap/fixtures/VmArrayPopString.moi $(BUILD_DIR)/vmArrayPopString.mlbc
	@output=$$( $(COMPILER_BUNDLE) $(BUILD_DIR)/vmArrayPopString.mlbc run) && test "$$(printf '%s' "$$output" | tr -d '\r')" = "popped"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/WarnMismatch.moi $(BUILD_DIR)/warnMismatch.mlbc > $(BUILD_DIR)/warn-mismatch.txt; then echo "expected comparison type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/warn-mismatch.txt | grep -Fqx "error[MOISL4008]: operator cannot be applied to these operand types at line 10, span 171..172"
	$(COMPILER_BUNDLE) bootstrap/fixtures/WarnCompare.moi $(BUILD_DIR)/warnCompare.mlbc > $(BUILD_DIR)/warn-compare.txt
	test ! -s $(BUILD_DIR)/warn-compare.txt
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/warnCompare.mlbc run; test "$$?" -eq 7

bootstrap-image-check: bootstrap-self-host
	@output=$$( $(COMPILER_BUNDLE) $(STAGE1_IMAGE)) && test "$$(printf '%s' "$$output" | tr -d '\r')" = "valid SnBC image"
	head -c 8 $(STAGE1_IMAGE) > $(BUILD_DIR)/truncated.mlbc
	@if $(COMPILER_BUNDLE) $(BUILD_DIR)/truncated.mlbc > $(BUILD_DIR)/image-error.txt; then echo "expected image failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/image-error.txt | grep -Fqx "invalid SnBC image"

# Diferencial: stdout e código de saída da VM Mois contra `moil run-mlbc`.
# vmEquality e vmHostText têm saída esperada fixa porque o run-mlbc v0.3.0
# compara strings por identidade e não repassa argumentos (ver evidence.md).
bootstrap-vm-image: bootstrap-build
	python3 scripts/test-vm-image.py $(COMPILER_BUNDLE)

bootstrap-vm: bootstrap-vm-image bootstrap-regex
	@for fixture in $(VM_DIFF_FIXTURES); do \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.mlbc || exit 1; \
		$(MOIL) run-mlbc $(BUILD_DIR)/$$fixture.mlbc > $(BUILD_DIR)/$$fixture.ref.txt; referenceExit=$$?; \
		$(COMPILER_BUNDLE) $(BUILD_DIR)/$$fixture.mlbc run > $(BUILD_DIR)/$$fixture.vm.txt; vmExit=$$?; \
		test "$$referenceExit" -eq "$$vmExit" || { echo "$$fixture: exit $$vmExit != $$referenceExit"; exit 1; }; \
		cmp $(BUILD_DIR)/$$fixture.ref.txt $(BUILD_DIR)/$$fixture.vm.txt || exit 1; \
		echo "vm differential ok: $$fixture (exit $$vmExit)"; \
	done
	tr -d '\r' < $(BUILD_DIR)/StringInterpolation.vm.txt | cmp - bootstrap/fixtures/expected/StringInterpolation.stdout
	$(COMPILER_BUNDLE) bootstrap/fixtures/VmEquality.moi $(BUILD_DIR)/vmEquality.mlbc
	test "$$( $(COMPILER_BUNDLE) $(BUILD_DIR)/vmEquality.mlbc run | tr -d '\r' | tr '\n' ' ')" = "true true true true true true false true false "
	$(COMPILER_BUNDLE) build bootstrap/fixtures/VmHostText.moi -o $(BUILD_DIR)/vmHostText.mlbc
	@MOIS_FIXTURE_TEXT=probe MOIS_FIXTURE_OUTPUT=$(BUILD_DIR)/vmHostText.txt $(COMPILER_BUNDLE) $(BUILD_DIR)/vmHostText.mlbc run extra > $(BUILD_DIR)/vmHostText.vm.txt 2> $(BUILD_DIR)/vmHostText.vm.err; status=$$?; \
		if [ "$$(tr -d '\r' < $(BUILD_DIR)/vmHostText.vm.txt | tr '\n' ' ')" != "true true true " ]; then \
			echo "VmHostText: exit $$status, MOIS_FIXTURE_OUTPUT=$(BUILD_DIR)/vmHostText.txt"; \
			echo "stdout:"; cat $(BUILD_DIR)/vmHostText.vm.txt; echo "stderr:"; cat $(BUILD_DIR)/vmHostText.vm.err; \
			ls -la $(BUILD_DIR) | head -5; exit 1; \
		fi
	test "$$(tr '\r' '\n' < $(BUILD_DIR)/vmHostText.txt)" = "probe"
	$(COMPILER_BUNDLE) bootstrap/fixtures/VmStackOverflow.moi $(BUILD_DIR)/vmStackOverflow.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/vmStackOverflow.mlbc run > $(BUILD_DIR)/vmStackOverflow.vm.txt; test "$$?" -eq 70
	tr '\r' '\n' < $(BUILD_DIR)/vmStackOverflow.vm.txt | grep -Fqx "runtime error: Stack overflow"
	$(COMPILER_BUNDLE) bootstrap/fixtures/VmVariantValue.moi $(BUILD_DIR)/vmVariantValue.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/vmVariantValue.mlbc run > $(BUILD_DIR)/vmVariantValue.vm.txt; test "$$?" -eq 3
	test "$$(tr -d '\r' < $(BUILD_DIR)/vmVariantValue.vm.txt | tr '\n' ' ')" = "true false true Red Amber "
	$(COMPILER_BUNDLE) bootstrap/fixtures/VmMatchNoArm.moi $(BUILD_DIR)/vmMatchNoArm.mlbc
	@$(COMPILER_BUNDLE) $(BUILD_DIR)/vmMatchNoArm.mlbc run > $(BUILD_DIR)/vmMatchNoArm.vm.txt; test "$$?" -eq 70
	tr '\r' '\n' < $(BUILD_DIR)/vmMatchNoArm.vm.txt | grep -Fqx "runtime error: bodyless routine trapped"

# A VM Mois executa a imagem do compilador, que compila as próprias fontes;
# a imagem resultante deve ser igual à stage1. Leva alguns minutos porque a
# VM Mois roda sobre a VM C embutida pelo `moil build`.
bootstrap-vm-self: bootstrap-self-host
	$(PRIVATE_SEED) MOIL_SELF_BUILD=1 SNL_OUTPUT=$(VM_STAGE_IMAGE) $(COMPILER_BUNDLE) $(STAGE1_IMAGE) run
	cmp $(STAGE1_IMAGE) $(VM_STAGE_IMAGE)

# Native backend (ADR-0005, ADR-0006): the Mois compiler emits aarch64
# assembly for the program plus the Mois runtime in bootstrap/runtime; the
# system `as`/`ld` only assemble and link. Numeric fixtures must match the
# exit status of the Mois executor and of `moil run-mlbc`; runtime fixtures
# must match the Mois executor's stdout and exit status.
NATIVE_LINK = as -arch arm64 $(BUILD_DIR)/$$fixture.s -o $(BUILD_DIR)/$$fixture.o && \
	ld -arch arm64 -platform_version macos $(SDK_VERSION) $(SDK_VERSION) -syslibroot $(SDK_PATH) -lSystem -e _main $(BUILD_DIR)/$$fixture.o -o $(BUILD_DIR)/$$fixture.native

bootstrap-generics: bootstrap-build
	python3 scripts/test-generic-contracts.py $(COMPILER_BUNDLE)
	@$(COMPILER_BUNDLE) run bootstrap/fixtures/projects/genericCollections/Main.moi; test "$$?" -eq 42 || exit 1
	@if $(COMPILER_BUNDLE) run bootstrap/fixtures/projects/orphanImpl/Main.moi > $(BUILD_DIR)/orphanImpl.txt 2>&1; then echo "expected orphan impl rejection"; exit 1; fi
	grep -F "error[MOISL4032]" $(BUILD_DIR)/orphanImpl.txt
	@for fixture in $(GENERIC_FIXTURES); do \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.mlbc || exit 1; \
		$(COMPILER_BUNDLE) $(BUILD_DIR)/$$fixture.mlbc run >/dev/null; test "$$?" -eq 42 || exit 1; \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.s native || exit 1; \
		$(NATIVE_LINK) || exit 1; \
		$(BUILD_DIR)/$$fixture.native >/dev/null; test "$$?" -eq 42 || exit 1; \
		echo "generic vm/native ok: $$fixture"; \
	done
	@test "$$(LC_ALL=C grep -aoF 'identity' $(BUILD_DIR)/GenericContext.mlbc | wc -l)" -eq 3
	@test "$$(LC_ALL=C grep -aoF 'make' $(BUILD_DIR)/GenericContext.mlbc | wc -l)" -eq 2
	@fixture=ImplBoundTwo; \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.mlbc || exit 1; \
		$(COMPILER_BUNDLE) $(BUILD_DIR)/$$fixture.mlbc run >/dev/null; test "$$?" -eq 84 || exit 1; \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.s native || exit 1; \
		$(NATIVE_LINK) || exit 1; \
		$(BUILD_DIR)/$$fixture.native >/dev/null; test "$$?" -eq 84 || exit 1; \
		echo "generic blanket impl vm/native ok: $$fixture"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericMethodArgument.moi $(BUILD_DIR)/InvalidGenericMethodArgument.mlbc > $(BUILD_DIR)/InvalidGenericMethodArgument.txt; then echo "expected InvalidGenericMethodArgument rejection"; exit 1; fi
	grep -F "error[MOISL4007]" $(BUILD_DIR)/InvalidGenericMethodArgument.txt
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericCallArity.moi $(BUILD_DIR)/InvalidGenericCallArity.mlbc > $(BUILD_DIR)/InvalidGenericCallArity.txt; then echo "expected InvalidGenericCallArity rejection"; exit 1; fi
	grep -F "error[MOISL4030]" $(BUILD_DIR)/InvalidGenericCallArity.txt
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidInferredPair.moi $(BUILD_DIR)/InvalidInferredPair.mlbc > $(BUILD_DIR)/InvalidInferredPair.txt; then echo "expected InvalidInferredPair rejection"; exit 1; fi
	grep -F "error[MOISL4007]" $(BUILD_DIR)/InvalidInferredPair.txt
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidExplicitMethodBound.moi $(BUILD_DIR)/InvalidExplicitMethodBound.mlbc > $(BUILD_DIR)/InvalidExplicitMethodBound.txt; then echo "expected InvalidExplicitMethodBound rejection"; exit 1; fi
	grep -F "error[MOISL4016]" $(BUILD_DIR)/InvalidExplicitMethodBound.txt
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericAnnotationBound.moi $(BUILD_DIR)/InvalidGenericAnnotationBound.mlbc > $(BUILD_DIR)/InvalidGenericAnnotationBound.txt; then echo "expected InvalidGenericAnnotationBound rejection"; exit 1; fi
	grep -F "error[MOISL4016]" $(BUILD_DIR)/InvalidGenericAnnotationBound.txt
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericNestedBound.moi $(BUILD_DIR)/InvalidGenericNestedBound.mlbc > $(BUILD_DIR)/InvalidGenericNestedBound.txt; then echo "expected InvalidGenericNestedBound rejection"; exit 1; fi
	grep -F "error[MOISL4016]" $(BUILD_DIR)/InvalidGenericNestedBound.txt
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericMissingType.moi $(BUILD_DIR)/InvalidGenericMissingType.mlbc > $(BUILD_DIR)/InvalidGenericMissingType.txt; then echo "expected missing type rejection"; exit 1; fi
	grep -F "error[MOISL4031]" $(BUILD_DIR)/InvalidGenericMissingType.txt
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericInference.moi $(BUILD_DIR)/invalidGenericInference.mlbc > $(BUILD_DIR)/generic-inference-error.txt; then echo "expected generic inference failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-inference-error.txt | grep -Fqx "error[MOISL4007]: argument type does not match parameter at line 8, span 117..118"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericBoxField.moi $(BUILD_DIR)/invalidGenericBoxField.mlbc > $(BUILD_DIR)/generic-box-error.txt; then echo "expected generic field type failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-box-error.txt | grep -Fqx "error[MOISL4003]: assignment type does not match field at line 9, span 126..127"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericTraitBound.moi $(BUILD_DIR)/invalidGenericTraitBound.mlbc > $(BUILD_DIR)/generic-bound-error.txt; then echo "expected inferred generic bound failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-bound-error.txt | grep -Fqx "error[MOISL4016]: type argument does not satisfy trait bound at line 15, span 184..185"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericMultiBound.moi $(BUILD_DIR)/invalidGenericMultiBound.mlbc > $(BUILD_DIR)/generic-multi-bound-error.txt; then echo "expected second generic bound failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-multi-bound-error.txt | grep -Fqx "error[MOISL4016]: type argument does not satisfy trait bound at line 16, span 318..319"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericMultiBoundForward.moi $(BUILD_DIR)/invalidGenericMultiBoundForward.mlbc > $(BUILD_DIR)/generic-multi-bound-forward-error.txt; then echo "expected second generic bound forwarding failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-multi-bound-forward-error.txt | grep -Fqx "error[MOISL4016]: type argument does not satisfy trait bound at line 12, span 259..260"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericAmbiguousBoundMethod.moi $(BUILD_DIR)/invalidGenericAmbiguousBoundMethod.mlbc > $(BUILD_DIR)/generic-ambiguous-bound-method-error.txt; then echo "expected ambiguous bound method failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-ambiguous-bound-method-error.txt | grep -Fqx "error[MOISL4022]: method is ambiguous across trait bounds at line 9, span 158..162"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericExplicitBound.moi $(BUILD_DIR)/invalidGenericExplicitBound.mlbc > $(BUILD_DIR)/generic-explicit-bound-error.txt; then echo "expected explicit generic bound failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-explicit-bound-error.txt | grep -Fqx "error[MOISL4016]: type argument does not satisfy trait bound at line 15, span 191..192"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericUnboundMethod.moi $(BUILD_DIR)/invalidGenericUnboundMethod.mlbc > $(BUILD_DIR)/generic-unbound-method-error.txt; then echo "expected unbound method failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-unbound-method-error.txt | grep -Fqx "error[MOISL4017]: method on generic type parameter requires a trait bound at line 5, span 189..190"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericClassBound.moi $(BUILD_DIR)/invalidGenericClassBound.mlbc > $(BUILD_DIR)/generic-class-bound-error.txt; then echo "expected generic class bound failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-class-bound-error.txt | grep -Fqx "error[MOISL4016]: type argument does not satisfy trait bound at line 15, span 162..165"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidDuplicateImpl.moi $(BUILD_DIR)/invalidDuplicateImpl.mlbc > $(BUILD_DIR)/duplicate-impl-error.txt; then echo "expected duplicate impl failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/duplicate-impl-error.txt | grep -Fqx "error[MOISL4018]: duplicate implementation for type and trait at line 10, span 156..163"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidMixedImpl.moi $(BUILD_DIR)/invalidMixedImpl.mlbc > $(BUILD_DIR)/mixed-impl-error.txt; then echo "expected mixed impl failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/mixed-impl-error.txt | grep -Fqx "error[MOISL4018]: duplicate implementation for type and trait at line 8, span 137..144"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericBoundForward.moi $(BUILD_DIR)/invalidGenericBoundForward.mlbc > $(BUILD_DIR)/generic-bound-forward-error.txt; then echo "expected generic bound forwarding failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-bound-forward-error.txt | grep -Fqx "error[MOISL4016]: type argument does not satisfy trait bound at line 14, span 260..261"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericMethodBound.moi $(BUILD_DIR)/invalidGenericMethodBound.mlbc > $(BUILD_DIR)/generic-method-bound-error.txt; then echo "expected generic method bound failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-method-bound-error.txt | grep -Fqx "error[MOISL4016]: type argument does not satisfy trait bound at line 20, span 354..355"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericStaticMethodBound.moi $(BUILD_DIR)/invalidGenericStaticMethodBound.mlbc > $(BUILD_DIR)/generic-static-method-bound-error.txt; then echo "expected static generic method bound failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-static-method-bound-error.txt | grep -Fqx "error[MOISL4016]: type argument does not satisfy trait bound at line 18, span 311..312"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericImplSpecialization.moi $(BUILD_DIR)/invalidGenericImplSpecialization.mlbc > $(BUILD_DIR)/generic-impl-specialization-error.txt; then echo "expected specialized generic impl rejection"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-impl-specialization-error.txt | grep -Fqx "error[MOISL2001]: parse error near \`int\` at line 8, span 122..125"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericImplParameter.moi $(BUILD_DIR)/invalidGenericImplParameter.mlbc > $(BUILD_DIR)/generic-impl-parameter-error.txt; then echo "expected generic impl parameter mismatch"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-impl-parameter-error.txt | grep -Fqx "error[MOISL2001]: parse error near \`U\` at line 8, span 122..123"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidGenericImplDuplicate.moi $(BUILD_DIR)/invalidGenericImplDuplicate.mlbc > $(BUILD_DIR)/generic-impl-duplicate-error.txt; then echo "expected duplicate generic impl failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/generic-impl-duplicate-error.txt | grep -Fqx "error[MOISL4018]: duplicate implementation for type and trait at line 11, span 171..178"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidDuplicateGenericMethod.moi $(BUILD_DIR)/invalidDuplicateGenericMethod.mlbc > $(BUILD_DIR)/duplicate-generic-method-error.txt; then echo "expected duplicate generic method failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/duplicate-generic-method-error.txt | grep -Fqx "error[MOISL4020]: duplicate method declaration at line 5, span 105..109"
	@if $(COMPILER_BUNDLE) bootstrap/fixtures/InvalidClassImplMethod.moi $(BUILD_DIR)/invalidClassImplMethod.mlbc > $(BUILD_DIR)/class-impl-method-error.txt; then echo "expected conflicting class and impl method failure"; exit 1; fi
	tr '\r' '\n' < $(BUILD_DIR)/class-impl-method-error.txt | grep -Fqx "error[MOISL4020]: duplicate method declaration at line 10, span 174..178"

bootstrap-native: bootstrap-build
	@set -e; source="$(BUILD_DIR)/ação.moi"; \
		cp bootstrap/fixtures/VmUtf8.moi "$$source"; \
		$(COMPILER_BUNDLE) run "$$source" > $(BUILD_DIR)/unicode-path.txt; \
		printf 'ação 🪐\n' | cmp - $(BUILD_DIR)/unicode-path.txt; \
		for invalid in '\300\200' '\355\240\200' '\364\220\200\200' '\342\202' '\200'; do \
			printf 'package probe\nfunc main(): int { let text = "%b"\n return 0 }\n' "$$invalid" > $(BUILD_DIR)/invalid-utf8.moi; \
			status=0; $(COMPILER_BUNDLE) analyze $(BUILD_DIR)/invalid-utf8.moi --schema-version 4 > $(BUILD_DIR)/invalid-utf8.json || status=$$?; \
			test "$$status" -eq 1; grep -Fq '"code":1001,"severity":1,"message":"lexical error","start":45,"end":46,"line":2' $(BUILD_DIR)/invalid-utf8.json; \
		done
	@fixture=PulsarProgress; \
		$(COMPILER_BUNDLE) build bootstrap/fixtures/$$fixture.moi --emit-asm aarch64-apple-darwin -o $(BUILD_DIR)/$$fixture.s && $(NATIVE_LINK) || exit 1; \
		$(COMPILER_BUNDLE) build bootstrap/fixtures/$$fixture.moi -o $(BUILD_DIR)/$$fixture.mlbc || exit 1; \
		for mode in vm native; do \
			dir=$$(mktemp -d "$(BUILD_DIR)/progress.XXXXXX") || exit 1; \
			if [ "$$mode" = vm ]; then (cd "$$dir" && "$(abspath $(COMPILER_BUNDLE))" ../$$fixture.mlbc run) > "$$dir/output" || exit 1; \
			else (cd "$$dir" && ../$$fixture.native) > "$$dir/output" || exit 1; fi; \
			LC_ALL=C sort "$$dir/output" > "$$dir/sorted"; printf '42\nleft\n' | cmp - "$$dir/sorted" || exit 1; \
		done
	@for fixture in $(NATIVE_FIXTURES); do \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.s native || exit 1; \
		$(NATIVE_LINK) || exit 1; \
		$(BUILD_DIR)/$$fixture.native; nativeExit=$$?; \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.mlbc || exit 1; \
		$(COMPILER_BUNDLE) $(BUILD_DIR)/$$fixture.mlbc run > /dev/null; vmExit=$$?; \
		$(MOIL) run-mlbc $(BUILD_DIR)/$$fixture.mlbc > /dev/null; referenceExit=$$?; \
		test "$$nativeExit" -eq "$$vmExit" -a "$$nativeExit" -eq "$$referenceExit" || { echo "$$fixture: native $$nativeExit vm $$vmExit ref $$referenceExit"; exit 1; }; \
		echo "native differential ok: $$fixture (exit $$nativeExit)"; \
	done
	@for fixture in $(NATIVE_RUNTIME_FIXTURES); do \
		case "$$fixture" in NativeHostIo|NativeMemory) $(COMPILER_BUNDLE) build bootstrap/fixtures/$$fixture.moi --emit-asm aarch64-apple-darwin -o $(BUILD_DIR)/$$fixture.s ;; *) $(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.s native ;; esac || exit 1; \
		$(NATIVE_LINK) || exit 1; \
		$(BUILD_DIR)/$$fixture.native alpha beta > $(BUILD_DIR)/$$fixture.native.txt; nativeExit=$$?; \
		case "$$fixture" in NativeHostIo|NativeMemory) $(COMPILER_BUNDLE) build bootstrap/fixtures/$$fixture.moi -o $(BUILD_DIR)/$$fixture.mlbc ;; *) $(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.mlbc ;; esac || exit 1; \
		$(COMPILER_BUNDLE) $(BUILD_DIR)/$$fixture.mlbc run alpha beta > $(BUILD_DIR)/$$fixture.vm.txt; vmExit=$$?; \
		test "$$nativeExit" -eq "$$vmExit" || { echo "$$fixture: native exit $$nativeExit != vm $$vmExit"; exit 1; }; \
		cmp $(BUILD_DIR)/$$fixture.native.txt $(BUILD_DIR)/$$fixture.vm.txt || exit 1; \
		case "$$fixture" in \
			PulsarMainFailure) test "$$vmExit" -eq 70 && printf 'runtime error: division by zero\n' | cmp - $(BUILD_DIR)/$$fixture.vm.txt || exit 1 ;; \
			PulsarAlias) test "$$vmExit" -eq 7 && printf '42\n' | cmp - $(BUILD_DIR)/$$fixture.vm.txt || exit 1 ;; \
			PulsarFailure|PulsarNestedFailure) test "$$vmExit" -eq 70 && printf 'runtime error: pop from empty array\n' | cmp - $(BUILD_DIR)/$$fixture.vm.txt || exit 1 ;; \
			VmUtf8RoundTrip) test "$$vmExit" -eq 0 && printf 'é € 🪐\n' | cmp - $(BUILD_DIR)/$$fixture.vm.txt || exit 1 ;; \
			VmUtf8) test "$$vmExit" -eq 0 && printf 'ação 🪐\n' | cmp - $(BUILD_DIR)/$$fixture.vm.txt || exit 1 ;; \
		esac; \
		echo "native runtime differential ok: $$fixture (exit $$nativeExit)"; \
	done
	@fixture=VmHostText; printf stale > $(BUILD_DIR)/vmHostText.txt; \
		$(COMPILER_BUNDLE) build bootstrap/fixtures/$$fixture.moi --emit-asm aarch64-apple-darwin -o $(BUILD_DIR)/$$fixture.s && $(NATIVE_LINK) || exit 1; \
		MOIS_FIXTURE_TEXT=probe MOIS_FIXTURE_OUTPUT=$(BUILD_DIR)/vmHostText.txt $(BUILD_DIR)/$$fixture.native extra > $(BUILD_DIR)/$$fixture.native.txt; test "$$?" -eq 1 || exit 1; \
		test "$$(tr -d '\r' < $(BUILD_DIR)/$$fixture.native.txt | tr '\n' ' ')" = "true true true " || exit 1; \
		test "$$(tr '\r' '\n' < $(BUILD_DIR)/vmHostText.txt)" = "probe" || exit 1; \
		echo "native host text ok: $$fixture (exit 1)"
	@for fixture in $(NATIVE_OWNERSHIP_FIXTURES); do \
		MOIS_MEMORY_REPORT=1 $(BUILD_DIR)/$$fixture.native alpha beta 2>&1 > /dev/null | grep -q "live blocks 0, live bytes 0" || { echo "$$fixture: memory still live at exit"; exit 1; }; \
	done; echo "native ownership ok: zero live blocks at exit"
	@fixture=NativeMemory; \
		MOIS_MEMORY_REPORT=1 $(BUILD_DIR)/$$fixture.native a 2>&1 > /dev/null | grep -o "peak bytes [0-9]*" > $(BUILD_DIR)/$$fixture.peak1.txt; \
		MOIS_MEMORY_REPORT=1 $(BUILD_DIR)/$$fixture.native a a a a a a a a 2>&1 > /dev/null | grep -o "peak bytes [0-9]*" > $(BUILD_DIR)/$$fixture.peak8.txt; \
		test -s $(BUILD_DIR)/$$fixture.peak1.txt && cmp $(BUILD_DIR)/$$fixture.peak1.txt $(BUILD_DIR)/$$fixture.peak8.txt || { echo "$$fixture: peak memory grows with iterations"; exit 1; }; \
		echo "native memory constant: $$(cat $(BUILD_DIR)/$$fixture.peak1.txt) for 20000 and 160000 iterations"
	@fixture=NativeCycle; \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.s native && $(NATIVE_LINK) || exit 1; \
		$(BUILD_DIR)/$$fixture.native > $(BUILD_DIR)/$$fixture.native.txt; test "$$?" -eq 70 || exit 1; \
		printf 'tree ok\nruntime error: strong reference cycle rejected for opcode 50\n' | cmp - $(BUILD_DIR)/$$fixture.native.txt || exit 1; \
		echo "native cycle rejected: $$fixture"
	@fixture=VmArrayPopEmpty; \
		$(COMPILER_BUNDLE) bootstrap/fixtures/$$fixture.moi $(BUILD_DIR)/$$fixture.s native && $(NATIVE_LINK) || exit 1; \
		$(BUILD_DIR)/$$fixture.native > $(BUILD_DIR)/$$fixture.native.txt; test "$$?" -eq 70 || exit 1; \
		tr '\r' '\n' < $(BUILD_DIR)/$$fixture.native.txt | grep -Fqx "runtime error: pop from empty array"

# N3: assemble the compiler's ordered source modules, compile that source to
# native assembly, then use the generated executable for two further builds.
# The assembly is the fixed-point artifact; Mach-O UUID/signature are not
# compared. `as` and `ld` remain host toolchain dependencies (N4 is separate).
NATIVE_MODULES := $(shell awk -F'|' '$$3 == "native" || $$4 == "native" { print $$1 }' bootstrap/compiler-modules.list)
NATIVE_COMPILER_SOURCES := $(subst $(COMPILER_ROOT)/app/CliVersion.moi,$(ROOT_PROJECT)/app/CliVersion.moi,$(NATIVE_MODULES))
NATIVE_COMPILER_SOURCE := $(BUILD_DIR)/compiler-joined.moi
NATIVE_COMPILER_ASSEMBLY := $(BUILD_DIR)/compiler-native.s
NATIVE_COMPILER_BINARY := $(BUILD_DIR)/compiler-native

bootstrap-native-self: bootstrap-build
	mkdir -p $(BUILD_DIR)
	printf 'package mois.compiler\nimport moilang.library.io.Console\nimport moilang.library.runtime.Runtime\n\n' > $(NATIVE_COMPILER_SOURCE)
	@for source in $(NATIVE_COMPILER_SOURCES); do sed '/^package /d; /^import /d' $$source >> $(NATIVE_COMPILER_SOURCE); done
	MOIS_NATIVE_SELF_BUILD=1 $(COMPILER_BUNDLE) $(NATIVE_COMPILER_SOURCE) $(NATIVE_COMPILER_ASSEMBLY) native
	as -arch arm64 $(NATIVE_COMPILER_ASSEMBLY) -o $(BUILD_DIR)/compiler-native.o
	ld -arch arm64 -platform_version macos $(SDK_VERSION) $(SDK_VERSION) -syslibroot $(SDK_PATH) -lSystem -e _main $(BUILD_DIR)/compiler-native.o -o $(NATIVE_COMPILER_BINARY)
	MOIS_NATIVE_SELF_BUILD=1 $(NATIVE_COMPILER_BINARY) $(NATIVE_COMPILER_SOURCE) $(BUILD_DIR)/compiler-native-stage2.s native
	cmp $(NATIVE_COMPILER_ASSEMBLY) $(BUILD_DIR)/compiler-native-stage2.s
	as -arch arm64 $(BUILD_DIR)/compiler-native-stage2.s -o $(BUILD_DIR)/compiler-native-stage2.o
	ld -arch arm64 -platform_version macos $(SDK_VERSION) $(SDK_VERSION) -syslibroot $(SDK_PATH) -lSystem -e _main $(BUILD_DIR)/compiler-native-stage2.o -o $(BUILD_DIR)/compiler-native-stage2
	MOIS_NATIVE_SELF_BUILD=1 $(BUILD_DIR)/compiler-native-stage2 $(NATIVE_COMPILER_SOURCE) $(BUILD_DIR)/compiler-native-stage3.s native
	cmp $(BUILD_DIR)/compiler-native-stage2.s $(BUILD_DIR)/compiler-native-stage3.s

LINUX_ARM64_IMAGE ?= mois-linux-aarch64:ci
LINUX_AMD64_IMAGE ?= mois-linux-x86_64:ci
# The x86_64 image uses the official snl binary. The ARM64 image has no snl:
# the host (which has snl) emits the ELF assembly and VM results, and the
# container only assembles, links and runs them, as in CI.
bootstrap-cli-linux-x86_64:
	docker build --platform linux/amd64 -f ci/linux-amd64.Dockerfile -t $(LINUX_AMD64_IMAGE) ci
	docker run --rm --platform linux/amd64 -v "$(CURDIR):/workspace" -w /workspace $(LINUX_AMD64_IMAGE) make bootstrap-cli-linux-ci

bootstrap-cli-linux-aarch64: bootstrap-native-linux-aarch64-emit
	docker build --platform linux/arm64 -f ci/linux-aarch64.Dockerfile -t $(LINUX_ARM64_IMAGE) ci
	docker run --rm --platform linux/arm64 -v "$(CURDIR):/workspace" -w /workspace $(LINUX_ARM64_IMAGE) make bootstrap-native-linux-aarch64-run

bootstrap-cli-linux-ci: bootstrap-build
	$(MAKE) -j1 bootstrap-smoke bootstrap-fixed-point bootstrap-vm bootstrap-oop bootstrap-target-cli

bootstrap-native-linux-aarch64:
	$(MAKE) bootstrap-cli-linux-aarch64

bootstrap-native-linux-aarch64-ci: bootstrap-build
	python3 scripts/test-native-linux-aarch64.py --compiler $(COMPILER_BUNDLE) --build-dir $(BUILD_DIR) --target aarch64-unknown-linux-gnu

# Split Linux AArch64 native gate for CI: the emit half runs where snl is
# available (any host), the run half on a Linux AArch64 host with binutils
# only. Output goes to build/bootstrap/native-aarch64-unknown-linux-gnu/.
LINUX_AARCH64_DIR := $(BUILD_DIR)/native-aarch64-unknown-linux-gnu
bootstrap-native-linux-aarch64-emit: bootstrap-build
	python3 scripts/test-native-linux-aarch64.py --phase emit --compiler $(COMPILER_BUNDLE) --build-dir $(LINUX_AARCH64_DIR)/fixtures --target aarch64-unknown-linux-gnu
	$(MAKE) bootstrap-native-self-emit NATIVE_TARGET=aarch64-unknown-linux-gnu

bootstrap-native-linux-aarch64-run:
	python3 scripts/test-native-linux-aarch64.py --phase run --build-dir $(LINUX_AARCH64_DIR)/fixtures
	$(MAKE) bootstrap-native-self-run NATIVE_TARGET=aarch64-unknown-linux-gnu
	$(MAKE) bootstrap-project-listing PROJECT_COMPILER=$(LINUX_AARCH64_DIR)/snl

# Native target selection. The compiler takes the target on its command line
# (`<in.moi> <out.s> --target <triple>`, or the older `native [<triple>]`);
# the triple fixes the executable format: Mach-O for aarch64-apple-darwin,
# ELF for the Linux triples. Choose it here with NATIVE_TARGET, for example
#   make bootstrap-native-target NATIVE_TARGET=aarch64-unknown-linux-gnu
NATIVE_TARGET ?= aarch64-apple-darwin
NATIVE_TARGETS := aarch64-apple-darwin aarch64-unknown-linux-gnu x86_64-unknown-linux-gnu
NATIVE_TARGET_DIR := $(BUILD_DIR)/native-$(NATIVE_TARGET)
ifeq ($(NATIVE_TARGET),aarch64-apple-darwin)
native_assemble = as -arch arm64 $(1) -o $(2)
native_link = ld -arch arm64 -platform_version macos $(SDK_VERSION) $(SDK_VERSION) -syslibroot $(SDK_PATH) -lSystem -e _main $(1) -o $(2)
else ifeq ($(NATIVE_TARGET),x86_64-unknown-linux-gnu)
native_assemble = as --64 $(1) -o $(2)
native_link = ld -m elf_x86_64 -static -e _start $(1) -o $(2)
else ifeq ($(NATIVE_TARGET),aarch64-unknown-linux-gnu)
native_assemble = as $(1) -o $(2)
native_link = ld -static -e _start $(1) -o $(2)
# Known divergence (docs/roadmap/evidence.md, 2026-11-22): a stage 1 emitted
# by the SnBC compiler on a Linux host (x86_64 or AArch64) is smaller than
# the native compiler's stage 2; emitted on macOS it is identical. The native
# fixed point (stage 2 = stage 3) stays mandatory.
NATIVE_STAGE1_CHECK ?= report
endif
# `required` fails when stage 1 (SnBC compiler) differs from stage 2 (native
# compiler); `report` prints a warning instead.
NATIVE_STAGE1_CHECK ?= required

bootstrap-cli-options: bootstrap-build
	sh scripts/test-cli-options.sh $(COMPILER_BUNDLE) "$$MOIL_BUILD_VERSION" $(NATIVE_TARGETS)

# Host-independent gate for target selection: every accepted command-line
# form emits the same assembly for a target, each triple emits its own
# object format, and malformed or unsupported targets fail with a message.
# Only assembly text is checked, so it runs on every CI host.
bootstrap-target-cli: bootstrap-cli-options
	@dir=$(BUILD_DIR)/target-cli; mkdir -p $$dir; \
	$(PRIVATE_SEED); export TEMP; \
	emit_target_assembly() { \
		output=$$1; shift; \
		$(COMPILER_BUNDLE) $(SMOKE_SOURCE) "$$output" "$$@" > "$$output.log" 2>&1 || { \
			echo "target CLI failed for $$*" >&2; cat "$$output.log" >&2; exit 1; \
		}; \
	}; \
	$(COMPILER_BUNDLE) --help > $$dir/help.txt; \
	tr -d '\r' < $$dir/help.txt | grep -Fq 'usage: moil --help' || exit 1; \
	$(COMPILER_BUNDLE) > $$dir/no-args.txt; status=$$?; \
	test "$$status" -eq 2 || { echo "no-argument exit $$status, expected 2"; exit 1; }; \
	tr -d '\r' < $$dir/no-args.txt | grep -Fq 'usage: moil --help' || exit 1; \
	for target in $(NATIVE_TARGETS); do \
		emit_target_assembly $$dir/$$target-flag.s --target $$target; \
		emit_target_assembly $$dir/$$target-native-flag.s native --target $$target; \
		emit_target_assembly $$dir/$$target-positional.s native $$target; \
		cmp $$dir/$$target-flag.s $$dir/$$target-native-flag.s || exit 1; \
		cmp $$dir/$$target-flag.s $$dir/$$target-positional.s || exit 1; \
		echo "target CLI forms agree: $$target"; \
	done; \
	emit_target_assembly $$dir/default.s native; \
	cmp $$dir/default.s $$dir/aarch64-apple-darwin-flag.s || { echo "default target is not aarch64-apple-darwin"; exit 1; }; \
	grep -q '__TEXT' $$dir/aarch64-apple-darwin-flag.s || { echo "Mach-O sections missing"; exit 1; }; \
	grep -q '@PAGE' $$dir/aarch64-apple-darwin-flag.s || { echo "Mach-O relocations missing"; exit 1; }; \
	awk '{ sub(/\r$$/, ""); if (/^ *\.section \.text$$/) found=1 } END { exit !found }' $$dir/aarch64-unknown-linux-gnu-flag.s || { echo "ELF text section missing"; exit 1; }; \
	grep -q ':lo12:' $$dir/aarch64-unknown-linux-gnu-flag.s || { echo "ELF relocations missing"; exit 1; }; \
	if grep -q '@PAGE\|__TEXT' $$dir/aarch64-unknown-linux-gnu-flag.s; then echo "Mach-O syntax in ELF output"; exit 1; fi; \
	grep -Fq 'syscall' $$dir/x86_64-unknown-linux-gnu-flag.s || { echo "AMD64 syscall missing"; exit 1; }; \
	grep -Fq 'leaq Lmois_registers(%rip), %r15' $$dir/x86_64-unknown-linux-gnu-flag.s || { echo "AMD64 register setup missing"; exit 1; }; \
	if $(COMPILER_BUNDLE) $(SMOKE_SOURCE) $$dir/unknown.s --target sparc-sun-solaris > $$dir/unknown.txt; then echo "expected unknown target failure"; exit 1; fi; \
	tr -d '\r' < $$dir/unknown.txt | grep -Fqx "native target is unknown or unsupported" || exit 1; \
	for args in "--target" "native --target" "bogus" "--target a b"; do \
		set -- $$args; \
		$(COMPILER_BUNDLE) $(SMOKE_SOURCE) $$dir/usage.s "$$@" > $$dir/usage.txt; status=$$?; \
		test "$$status" -eq 2 || { echo "[$$args] exit $$status, expected usage error 2"; exit 1; }; \
		grep -q '^usage: ' $$dir/usage.txt || exit 1; \
	done; \
	echo "target cli ok: $(NATIVE_TARGETS)"

# Builds and runs the native fixtures and the native compiler for
# NATIVE_TARGET on a matching host (assembly and linking need its toolchain).
bootstrap-native-target: bootstrap-build
ifeq ($(NATIVE_TARGET),aarch64-apple-darwin)
	$(MAKE) bootstrap-native
else ifeq ($(NATIVE_TARGET),aarch64-unknown-linux-gnu)
	python3 scripts/test-native-linux-aarch64.py --compiler $(COMPILER_BUNDLE) --build-dir $(NATIVE_TARGET_DIR)/fixtures --target $(NATIVE_TARGET)
else
	@echo "native build for $(NATIVE_TARGET) is not available (targets with a backend: aarch64-apple-darwin aarch64-unknown-linux-gnu)"; exit 1
endif
	$(MAKE) bootstrap-native-self-target NATIVE_TARGET=$(NATIVE_TARGET)

# The moil compiler itself as a native executable for NATIVE_TARGET: stage 1
# is compiled by the SnBC compiler, stages 2 and 3 by the native compiler
# just built; their assembly must be identical (same rule as N3).
# The two halves can run on different hosts: -emit needs snl (any host),
# -run needs only the target's as/ld (CI runs it on a Linux ARM64 runner).
bootstrap-native-self-target: bootstrap-native-self-emit
	$(MAKE) bootstrap-native-self-run NATIVE_TARGET=$(NATIVE_TARGET)

bootstrap-native-self-emit: bootstrap-build
	mkdir -p $(NATIVE_TARGET_DIR)
	printf 'package mois.compiler\nimport moilang.library.io.Console\nimport moilang.library.runtime.Runtime\n\n' > $(NATIVE_TARGET_DIR)/compiler-joined.moi
	@for source in $(NATIVE_COMPILER_SOURCES); do sed '/^package /d; /^import /d' $$source >> $(NATIVE_TARGET_DIR)/compiler-joined.moi; done
	MOIS_NATIVE_SELF_BUILD=1 $(COMPILER_BUNDLE) $(NATIVE_TARGET_DIR)/compiler-joined.moi $(NATIVE_TARGET_DIR)/stage1.s --target $(NATIVE_TARGET)

bootstrap-native-self-run:
	@test -n '$(call native_link,in,out)' || { echo "native compiler build for $(NATIVE_TARGET) is not available"; exit 1; }
	@test -f $(NATIVE_TARGET_DIR)/stage1.s || { echo "missing $(NATIVE_TARGET_DIR)/stage1.s; run bootstrap-native-self-emit first"; exit 1; }
	$(call native_assemble,$(NATIVE_TARGET_DIR)/stage1.s,$(NATIVE_TARGET_DIR)/stage1.o)
	$(call native_link,$(NATIVE_TARGET_DIR)/stage1.o,$(NATIVE_TARGET_DIR)/snl-stage1)
	MOIS_NATIVE_SELF_BUILD=1 $(NATIVE_TARGET_DIR)/snl-stage1 $(NATIVE_TARGET_DIR)/compiler-joined.moi $(NATIVE_TARGET_DIR)/stage2.s --target $(NATIVE_TARGET)
	@if cmp -s $(NATIVE_TARGET_DIR)/stage1.s $(NATIVE_TARGET_DIR)/stage2.s; then \
		echo "stage1.s == stage2.s"; \
	elif [ "$(NATIVE_STAGE1_CHECK)" = report ]; then \
		echo "warning: stage1.s (SnBC compiler) differs from stage2.s (native compiler) for $(NATIVE_TARGET); known divergence, see docs/roadmap/evidence.md"; \
	else \
		cmp $(NATIVE_TARGET_DIR)/stage1.s $(NATIVE_TARGET_DIR)/stage2.s; \
	fi
	$(call native_assemble,$(NATIVE_TARGET_DIR)/stage2.s,$(NATIVE_TARGET_DIR)/stage2.o)
	$(call native_link,$(NATIVE_TARGET_DIR)/stage2.o,$(NATIVE_TARGET_DIR)/snl)
	MOIS_NATIVE_SELF_BUILD=1 $(NATIVE_TARGET_DIR)/snl $(NATIVE_TARGET_DIR)/compiler-joined.moi $(NATIVE_TARGET_DIR)/stage3.s --target $(NATIVE_TARGET)
	cmp $(NATIVE_TARGET_DIR)/stage2.s $(NATIVE_TARGET_DIR)/stage3.s
	@echo "native snl ok for $(NATIVE_TARGET): $(NATIVE_TARGET_DIR)/snl"

# Runs the VM and native self-host gates twice from separate source snapshots
# and clean output trees, then records source/toolchain/artifact hashes.
bootstrap-reproducible:
	SNL=$(MOIL) python3 scripts/bootstrap-reproducible.py

# Complete the local release gates serially because they share BUILD_DIR.
# This assembles a local artifact only; publishing remains a separate action.
bootstrap-prerelease: export MOIL_BUILD_VERSION = $(MOIS_RELEASE_VERSION)
bootstrap-prerelease:
	@set -e; for gate in bootstrap-check bootstrap-analysis-identity bootstrap-self-imports bootstrap-smoke bootstrap-image-check bootstrap-vm bootstrap-diagnostics bootstrap-generics bootstrap-oop bootstrap-project bootstrap-native bootstrap-oop-native bootstrap-library bootstrap-seed-fixed-point bootstrap-fixed-point bootstrap-vm-self bootstrap-native-self bootstrap-reproducible; do \
		$(MAKE) -j1 --no-print-directory $$gate; \
	done
	python3 scripts/package-prerelease.py $(MOIS_RELEASE_VERSION)

# textBytes belongs to the self-hosted compiler. Keep this fixture out of
# the predecessor source checker and compare the two supporting backends.
bootstrap-regex: bootstrap-build
	@{ cat bootstrap/fixtures/LibraryRegex.moi && grep -hEv '^(package|import) ' $(LIBRARY_ROOT)/text/Regex.moi; } > $(BUILD_DIR)/LibraryRegex.joined.moi
	$(COMPILER_BUNDLE) $(BUILD_DIR)/LibraryRegex.joined.moi $(BUILD_DIR)/LibraryRegex.mlbc
	$(COMPILER_BUNDLE) $(BUILD_DIR)/LibraryRegex.mlbc run > $(BUILD_DIR)/LibraryRegex.vm.txt
	tr -d '\r' < $(BUILD_DIR)/LibraryRegex.vm.txt | grep -Fxq 'regex ok'

bootstrap-meta:
	mkdir -p $(BUILD_DIR)
	$(MOIL) run bootstrap/fixtures/projects/meta/Main.moi > $(BUILD_DIR)/GeneratedMeta.moi
	@result=0; $(MOIL) run $(BUILD_DIR)/GeneratedMeta.moi || result=$$?; test "$$result" -eq 42

bootstrap-library: bootstrap-library-root bootstrap-regex
	$(MAKE) bootstrap-meta MOIL="$(COMPILER_BUNDLE)"
	@fixture=LibraryRegex; \
		$(COMPILER_BUNDLE) $(BUILD_DIR)/LibraryRegex.joined.moi $(BUILD_DIR)/LibraryRegex.s native && \
		$(NATIVE_LINK) && \
		MOIS_MEMORY_REPORT=1 $(BUILD_DIR)/LibraryRegex.native > $(BUILD_DIR)/LibraryRegex.native.txt 2> $(BUILD_DIR)/LibraryRegex.memory.txt && \
		cmp $(BUILD_DIR)/LibraryRegex.vm.txt $(BUILD_DIR)/LibraryRegex.native.txt && \
		grep -q "live blocks 0, live bytes 0" $(BUILD_DIR)/LibraryRegex.memory.txt
	@for fixture in $(LIBRARY_FIXTURES); do \
		vmExit=$$(cat bootstrap/fixtures/expected/$$fixture.status); \
		$(COMPILER_BUNDLE) build bootstrap/fixtures/$$fixture.moi --emit-asm aarch64-apple-darwin -o $(BUILD_DIR)/$$fixture.s || exit 1; \
		$(NATIVE_LINK) || exit 1; \
		MOIS_MEMORY_REPORT=1 $(BUILD_DIR)/$$fixture.native > $(BUILD_DIR)/$$fixture.native.txt 2> $(BUILD_DIR)/$$fixture.memory.txt; nativeExit=$$?; \
		test "$$nativeExit" -eq "$$vmExit" || { echo "$$fixture: native exit $$nativeExit != $$vmExit"; exit 1; }; \
		cmp $(BUILD_DIR)/$$fixture.native.txt $(BUILD_DIR)/$$fixture.vm.txt || exit 1; \
		grep -q "live blocks 0, live bytes 0" $(BUILD_DIR)/$$fixture.memory.txt || { echo "$$fixture: memory still live at exit"; exit 1; }; \
		echo "library native ok: $$fixture (exit $$nativeExit, zero live blocks)"; \
	done

# Generic library modules need the self-hosted frontend and VM. Compare
# direct project execution and saved images against the original SPEC-0001
# output and exit status. bootstrap-library also checks the native backend.
bootstrap-library bootstrap-library-root: export MOIL_LIBRARY_ROOT := $(abspath $(LIBRARY_ROOT))
bootstrap-library bootstrap-library-root: export MOIL_COLLECTIONS_ROOT := $(abspath $(LIBRARY_ROOT))/collections
bootstrap-library-root: bootstrap-build
	@for fixture in $(LIBRARY_FIXTURES); do \
		source=bootstrap/fixtures/$$fixture.moi; \
		expected=bootstrap/fixtures/expected/$$fixture; \
		$(COMPILER_BUNDLE) build $$source -o $(BUILD_DIR)/$$fixture.mlbc || exit 1; \
		$(COMPILER_BUNDLE) $(BUILD_DIR)/$$fixture.mlbc run > $(BUILD_DIR)/$$fixture.vm.txt; vmExit=$$?; \
		$(COMPILER_BUNDLE) run $$source > $(BUILD_DIR)/$$fixture.project.txt; projectExit=$$?; \
		test "$$vmExit" -eq "$$projectExit" && test "$$vmExit" -eq "$$(cat $$expected.status)" || \
			{ echo "$$fixture: project $$projectExit, VM $$vmExit, expected $$(cat $$expected.status)"; exit 1; }; \
		output=$(BUILD_DIR)/$$fixture.vm.txt; \
		cmp "$$output" $(BUILD_DIR)/$$fixture.project.txt || exit 1; \
		if test -n "$(WINDOWS_HOST)"; then sed 's/\r$$//' "$$output" > "$$output.lf" || exit 1; output=$$output.lf; fi; \
		cmp $$expected.stdout "$$output" || { echo "$$fixture: stdout differs from expected"; exit 1; }; \
		echo "library ok: $$fixture (project and image match expected, exit $$vmExit)"; \
	done

# Exercise the same compiler in four processes. Two independent project
# roots export the same qualified names with different return values.
bootstrap-concurrency: bootstrap-build
	@set -eu; \
	probe=$$(mktemp -d "$(BUILD_DIR)/parallel.XXXXXX"); \
	mkdir "$$probe/shared"; \
	export TEMP="$$PWD/$$probe/shared"; \
	$(COMPILER_BUNDLE) --help > "$$probe/help"; \
	printf 'mois bootstrap ok\n' > "$$probe/hello"; \
	for project in first second; do \
		cp -R bootstrap/fixtures/projects/homonyms "$$probe/$$project"; \
		printf '%s\n' "$$probe/$$project/left/Item.moi" "$$probe/$$project/right/Item.moi" > "$$probe/$$project/modules.list"; \
	done; \
	sed 's/return 40/return 41/g' bootstrap/fixtures/projects/homonyms/left/Item.moi > "$$probe/second/left/Item.moi"; \
	batch=0; while [ "$$batch" -lt 10 ]; do \
		pids=""; for worker in 0 1 2 3; do ( \
			out="$$probe/out$$worker"; index=0; \
			while [ "$$index" -lt 25 ]; do \
				case $$(((index + worker) % 4)) in \
					0) $(COMPILER_BUNDLE) --help > "$$out" 2>&1; cmp "$$probe/help" "$$out" ;; \
					1) $(COMPILER_BUNDLE) run bootstrap/fixtures/Hello.moi > "$$out" 2>&1; cmp "$$probe/hello" "$$out" ;; \
					*) project=first; expected=42; \
						if [ $$(((index + worker) % 4)) -eq 3 ]; then project=second; expected=43; fi; \
						status=0; MOIS_MODULE_MANIFEST="$$probe/$$project/modules.list" $(COMPILER_BUNDLE) run "$$probe/$$project/Main.moi" > "$$out" 2>&1 || status=$$?; \
						test "$$status" -eq "$$expected"; test ! -s "$$out" ;; \
				esac; index=$$((index + 1)); \
			done \
		) & pids="$$pids $$!"; done; \
		failed=0; for pid in $$pids; do wait "$$pid" || failed=1; done; \
		test "$$failed" -eq 0; batch=$$((batch + 1)); \
	done; \
	test -z "$$(ls -A "$$probe/shared")"; \
	echo "shared TEMP ok: 10 batches of 100 invocations"

# Use real project imports for the VM. The native CLI still consumes one
# source buffer, so stage the same declarations in dependency order.
bootstrap-pointers: bootstrap-build
	@set -e; for source in bootstrap/library/memory/pointer/*.moi; do \
		name=$${source##*/}; name=$${name%.moi}; \
		printf '%s\n' "$$name" | grep -Eq '^[A-Z][A-Za-z0-9]*Pointer$$' && \
		grep -Eq "^class $$name<" "$$source" && \
		grep -Eq "^impl Pointer for $$name<" "$$source" || { echo "invalid Pointer declaration in $$source"; exit 1; }; \
	done
	@for source in bootstrap/fixtures/memory/*.moi; do \
		name=$${source##*/}; name=$${name%.moi}; \
		test "$$(grep -c "^$$name " bootstrap/fixtures/memory/manifest)" = 1 || { echo "expected one manifest entry for $$name"; exit 1; }; \
	done
	@set -e; while read -r fixture expected span; do \
		case "$$fixture" in ''|'#'*) continue;; esac; \
		input=bootstrap/fixtures/memory/$$fixture.moi; prefix=$(BUILD_DIR)/$$fixture; \
		status=0; $(COMPILER_BUNDLE) run "$$input" > "$$prefix.project.log" 2>&1 || status=$$?; \
		{ echo 'package memory'; awk '!/^(package|import) /' bootstrap/library/core/Releasable.moi bootstrap/library/memory/contract/*.moi bootstrap/library/core/Option.moi bootstrap/library/core/Some.moi bootstrap/library/core/None.moi bootstrap/library/memory/pointer/*.moi bootstrap/library/memory/Region.moi "$$input"; } > "$$prefix.unit.moi"; \
		case "$$expected" in MOISL*) \
			test "$$status" = 1 && grep -Fq "error[$$expected]" "$$prefix.project.log" && grep -Fq "source span $$span in " "$$prefix.project.log" || { cat "$$prefix.project.log"; exit 1; }; \
			status=0; $(COMPILER_BUNDLE) analyze "$$prefix.unit.moi" --schema-version 2 > "$$prefix.analysis.json" || status=$$?; \
			test "$$status" = 1 && grep -Fq "\"code\":$${expected#MOISL}," "$$prefix.analysis.json" || { echo "analysis disagrees on $$fixture"; exit 1; }; \
			status=0; $(COMPILER_BUNDLE) "$$prefix.unit.moi" "$$prefix.s" native > "$$prefix.native.log" 2>&1 || status=$$?; \
			test "$$status" = 1 && grep -Fq "error[$$expected]" "$$prefix.native.log" || { cat "$$prefix.native.log"; exit 1; };; \
		*) \
			test "$$status" = "$$expected" || { cat "$$prefix.project.log"; exit 1; }; \
			$(COMPILER_BUNDLE) "$$prefix.unit.moi" "$$prefix.s" native > "$$prefix.native.log"; \
			$(NATIVE_LINK) || exit 1; \
			status=0; MOIS_MEMORY_REPORT=1 "$$prefix.native" > "$$prefix.out" 2> "$$prefix.memory" || status=$$?; \
			test "$$status" = "$$expected"; cmp "$$prefix.project.log" "$$prefix.out"; \
			if test "$$expected" = 70; then \
				printf 'runtime error: pop from empty array\n' | cmp - "$$prefix.out"; \
			else grep -q 'live blocks 0, live bytes 0' "$$prefix.memory"; fi;; \
		esac; echo "pointer ok: $$fixture ($$expected)"; \
	done < bootstrap/fixtures/memory/manifest

# Self-hosted ARM64 CLI with the matching runtime sources and host linker driver.
PREFIX ?= $(HOME)/.local
MOIL_NATIVE_CORE ?= $(BUILD_DIR)/compiler-native-stage2
install-native-cli:
	test -x "$(MOIL_NATIVE_CORE)"
	install -d "$(DESTDIR)$(PREFIX)/bin" "$(DESTDIR)$(PREFIX)/libexec/moil/bootstrap/runtime"
	install -m 755 "$(MOIL_NATIVE_CORE)" "$(DESTDIR)$(PREFIX)/libexec/moil/moil-core"
	install -m 644 bootstrap/runtime-modules.list "$(DESTDIR)$(PREFIX)/libexec/moil/bootstrap/"
	install -m 644 bootstrap/runtime/*.moi "$(DESTDIR)$(PREFIX)/libexec/moil/bootstrap/runtime/"
	@cd bootstrap/library && find . -type f \( -name '*.moi' -o -name moislang.properties \) -print | while IFS= read -r file; do \
		target="$(abspath $(DESTDIR)$(PREFIX))/libexec/moil/bootstrap/library/$$file"; \
		install -d "$${target%/*}" && install -m 644 "$$file" "$$target" || exit 1; \
	done
	# Avoid stale integer collections when upgrading an existing installation.
	@for old in array/IntCell array/IntArray heap/BinaryHeap tree/BinaryTree tree/TreeNode map/IntMap map/MapEntry set/IntSet queue/IntQueue stack/IntStack; do \
		$(RM) "$(DESTDIR)$(PREFIX)/libexec/moil/bootstrap/library/collections/$$old.moi" || exit 1; \
	done
	@for old in IntCursor IntMapper IntPredicate IntReducer IntConsumer; do \
		$(RM) "$(DESTDIR)$(PREFIX)/libexec/moil/bootstrap/library/flow/$$old.moi" || exit 1; \
	done
	# Retire the browser adapter and legacy descriptor modules on upgrades.
	$(RM) "$(DESTDIR)$(PREFIX)/libexec/moil/bootstrap/library/webassembly/WebAssembly.moi"
	@for old in KClass KProperty0 KProperty1 KProperty2; do \
		$(RM) "$(DESTDIR)$(PREFIX)/libexec/moil/bootstrap/library/reflection/$$old.moi" || exit 1; \
	done
	install -m 755 scripts/moil "$(DESTDIR)$(PREFIX)/bin/moil"

test-native-cli:
	$(MAKE) install-native-cli PREFIX="$(CURDIR)/$(BUILD_DIR)/native-cli-test" DESTDIR=
	sh scripts/test-cli-options.sh "$(BUILD_DIR)/native-cli-test/bin/moil" "$$MOIL_BUILD_VERSION" $(NATIVE_TARGETS)
	sh scripts/test-native-cli.sh "$(BUILD_DIR)/native-cli-test/bin/moil"
	sh scripts/test-checked-files.sh "$(BUILD_DIR)/native-cli-test/bin/moil"
	sh scripts/test-checked-process.sh "$(BUILD_DIR)/native-cli-test/bin/moil"
	sh scripts/test-child-process.sh "$(BUILD_DIR)/native-cli-test/bin/moil"

test-reflection-flow:
	python3 scripts/test-reflection-flow.py "$(MOIL)" $(if $(filter Darwin-arm64,$(shell uname -s)-$(shell uname -m)),--native)

# Use the self-hosted CLI for consumer projects. MOIL can point to the predecessor.
LIBRARY_CLI ?= moil
LIBRARY_NATIVE ?= $(if $(filter Darwin-arm64,$(BOOTSTRAP_HOST)),--native)
library-architecture:
	python3 scripts/check-library-architecture.py --root "$(LIBRARY_ROOT)"

.PHONY: library-errors
library-errors:
	sh scripts/test-library-contracts.sh "$(LIBRARY_CLI)" --library "$(LIBRARY_ROOT)" \
		--case errorContracts --case libraryErrors --case streamErrors --case integerMath --case resultMatch $(LIBRARY_NATIVE)

library-contracts:
	sh scripts/test-library-contracts.sh "$(LIBRARY_CLI)" --library "$(LIBRARY_ROOT)" $(LIBRARY_NATIVE)

library-embedded-sim:
	sh scripts/test-library-contracts.sh "$(LIBRARY_CLI)" --library "$(LIBRARY_ROOT)" --case telemetry $(LIBRARY_NATIVE)

library-all: library-architecture library-contracts
	MOIL_LIBRARY_ROOT="$(abspath $(LIBRARY_ROOT))" MOIL_COLLECTIONS_ROOT="$(abspath $(LIBRARY_ROOT))/collections" MOIL_FLOW_ROOT="$(abspath $(LIBRARY_ROOT))/flow" \
	MOIL_REFLECTION_ROOT="$(abspath $(LIBRARY_ROOT))/reflection" MOIL_MEMORY_ROOT="$(abspath $(LIBRARY_ROOT))/memory" \
	python3 scripts/test-reflection-flow.py "$(LIBRARY_CLI)" $(LIBRARY_NATIVE)
