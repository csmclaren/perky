# Perky  🐿️

Perky is a library and command-line interface (CLI) for evaluating and optimizing keyboard layouts.

It is intended for use by designers, researchers, and enthusiasts who want a principled, data-driven method to quantitatively assess and improve the efficiency of keyboard layouts, using metrics derived from [n‑gram tables](docs/build/perky.md#n-gram-tables) and the ergonomics of the hand.

Perky's unique feature is a high-performance, parallelized, and permutation-based analysis engine that can exhaustively determine the best keyboard layouts given specific constraints.

## Features

- Customizable input

  Specify your layout, key assignments, and the n‑gram frequency data to be used for analysis. Defaults are included to get you started quickly.

- Comprehensive scoring engine

  Evaluate your layout using a wide range of [metrics](docs/build/perky.md#metrics). Scores are calculated based on digit (finger or thumb) movement and n‑gram frequency data, reflecting real-world usage patterns.

- High-performance permutation engine

  (Optionally) use placeholders for certain key assignments and provide the set of characters that should be assigned to those and Perky will permute all possibilities, ranking the (potentially trillions of) records according to your desired metric.

- Expressive sorting, filtering, and selection

  Sort records by one or more metrics (each in ascending or descending order), filter by multiple criteria using a built-in mini-language, and select a specific subset for output.

- Rich output

  Export human-readable (and colourful) text or structured [JSON](https://ecma-international.org/publications-and-standards/standards/ecma-404/), with optional metadata, details, and summaries.

## Documentation

This project includes a user manual which includes information on how to install this package.

The user manual is available here, in various formats:

- [HTML](docs/build/perky.html)
- [Markdown](docs/build/perky.md)

The HTML version is a single file. To view it, download it then open it in a browser.

## Author and copyright

This project was written and copyrighted in 2025-2026 by Chris McLaren ([@csmclaren](https://github.com/csmclaren)).

## License

Unless otherwise noted, all files in this project are licensed under the [MIT License](https://choosealicense.com/licenses/mit/). See the [LICENSE](LICENSE.txt) file for details.

The n‑gram tables in `resources/charfreq-dfko/` are derived from the dataset of [Observations on Typing from 136 Million Keystrokes](https://userinterfaces.aalto.fi/136Mkeystrokes/) (Dhakal, Feit, Kristensson, and Oulasvirta, 2018) and are not covered by the MIT License. The authors of the study license the dataset under these terms: "You are free to use this data for non-commercial use in your own research or projects with attribution to the authors."

The n‑gram tables in `resources/charfreq-google/` are derived from [Peter Norvig's analysis](https://norvig.com/mayzner.html) of the Google Books N-Grams and are not covered by the MIT License. Google licenses the N-Grams under the [Creative Commons Attribution 3.0 Unported License](https://creativecommons.org/licenses/by/3.0/).
