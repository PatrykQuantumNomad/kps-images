
# Utils Makefile Guide

This guide provides detailed instructions on using the Makefile included in this project. The Makefile facilitates running Bats tests and generating coverage reports with `kcov`, leveraging Docker for a consistent and isolated testing environment.

## Overview

The Makefile automates several tasks, including:

- Running unit tests written with Bats.
- Generating code coverage reports using `kcov`.
- Building a custom Docker image that includes `kcov` and additional tools required for testing.
- Cleaning up generated files and directories.

## Key Components

- `TESTS_DIR`: Directory containing Bats test files.
- `COVERAGE_DIR`: Directory where coverage reports will be generated.
- `LIB_DIR`: Directory containing library scripts or Bats support files.
- `DOCKER_IMAGE_NAME`: Name of the Docker image to be used for running `kcov`.
- `BATS`: Command to run Bats tests, pointing to the local Bats installation.
- `KCOV`: Command setup for running `kcov` within Docker.

## Usage

### Running Tests

To run all tests:

```bash
make tests
```

To run a specific test file:

```bash
make tests TEST_FILE=tests/test_specific.bats
```

### Generating Coverage Reports

To generate coverage reports for all tests:

```bash
make coverage
```

To generate a coverage report for a specific test file:

```bash
make coverage TEST_FILE=tests/test_specific.bats
```

### Building the Docker Image

To build the custom Docker image used for testing and coverage:

```bash
make build-docker
```

### Cleaning Up

To remove the generated coverage directory and its contents:

```bash
make clean
```

### Checking Dependencies

To check if required dependencies (`docker`, `awk`) are installed:

```bash
make check-deps
```

### Enabling Verbose Mode

To enable verbose output for debugging purposes, set the `VERBOSE` environment variable to `1`:

```bash
make VERBOSE=1 <target>
```

Replace `<target>` with your desired make target, such as `tests` or `coverage`.

## Customization

You can customize the Makefile by modifying the variables at the top, such as `TESTS_DIR`, `COVERAGE_DIR`, `LIB_DIR`, and `DOCKER_IMAGE_NAME`, to fit your project's structure and requirements.

## Getting Started with Testing

To get started with testing, follow these steps in order:

1. **Build the Docker Image**

   Before running tests or generating coverage reports, you need to build the custom Docker image that includes `kcov` and `jq`. This ensures that all the necessary tools are available in the Docker environment for testing and coverage analysis.

   ```bash
   make build-docker
   ```

2. **Run Tests**

   After building the Docker image, you can run the tests. To run all tests, use:

   ```bash
   make tests
   ```

   To run a specific test file, specify the `TEST_FILE` variable:

   ```bash
   make tests TEST_FILE=tests/test_specific.bats
   ```

3. **Generate Coverage Reports**

   To generate coverage reports for all tests, use:

   ```bash
   make coverage
   ```

   Similarly, to generate a coverage report for a specific test file, specify the `TEST_FILE` variable:

   ```bash
   make coverage TEST_FILE=tests/test_specific.bats
   ```

   Coverage reports will be generated in the `$(COVERAGE_DIR)` directory.

4. **View Coverage Reports**

   After generating coverage reports, you can view them by opening the HTML files located in the `$(COVERAGE_DIR)` directory in your web browser.

5. **Clean Up**

   If you wish to clean up and remove the generated coverage reports, use:

   ```bash
   make clean
   ```

Following these steps will help you efficiently run tests and generate coverage reports for your project.
