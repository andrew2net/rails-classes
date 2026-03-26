# Rails::Classes

Interactive HTML visualization of class inheritance and module relationships in Rails applications.

Uses runtime reflection to introspect your app's classes and modules, then generates a single self-contained HTML file with an interactive D3.js diagram — no external dependencies needed.

## Installation

Add to your Gemfile:

```ruby
gem "rails-classes", group: :development
```

Then run:

```bash
bundle install
```

## Usage

Generate a class diagram from within your Rails app:

```bash
rake rails:classes
```

This produces a self-contained HTML file at `docs/classes.html` (configurable).

### What it captures

- **Inheritance** — `superclass` relationships (solid edges)
- **Includes** — included modules (dashed edges)
- **Extends** — extended modules (dotted edges)
- Source file location for each class/module

### Diagram features

- Force-directed and tree hierarchy layout modes
- Zoom and pan
- Namespace filtering
- Search
- Class/module toggle
- Click a node to see its file path in the sidebar

## Configuration

Create an initializer at `config/initializers/rails_classes.rb`:

```ruby
Rails::Classes.configure do |c|
  c.output_path  = "docs/classes.html"  # default
  c.include_gems = false                 # include gem-origin classes
  c.namespaces   = []                    # empty = all app code
  c.exclude      = []                    # class/module names to skip
  c.title        = "Class Diagram"       # page title
  c.theme        = :auto                 # :auto, :light, or :dark
end
```

## Requirements

- Ruby >= 3.1
- Rails >= 7.0

## Development

```bash
bundle install
bundle exec rake spec       # run tests
bundle exec rubocop          # lint
```

## License

The gem is available as open source under the terms of the [MIT License](LICENSE.txt).
