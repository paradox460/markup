# Used by "mix format"
[
  plugins: [Quokka],
  # Config sorting moves comments away from the calls they describe.
  quokka: [exclude: [:configs]],
  inputs: ["{mix,.formatter}.exs", "{config,lib,test}/**/*.{ex,exs}"]
]
