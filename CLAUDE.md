# Rails::Classes

A Ruby gem that uses runtime reflection to build interactive HTML diagrams
of class inheritance and module include/extend relationships in Rails applications.

## Project Overview

- **Gem name:** rails-classes
- **Module namespace:** Rails::Classes
- **Type:** Ruby gem (Rails-aware, requires Rails)
- **Output:** Single self-contained HTML file with D3.js interactive diagram
- **Invocation:** Rake task (`rake rails:classes`)
- **Sister gem:** rails-schema (follow similar conventions)

## Architecture
```
lib/
  rails/
    classes.rb                      # Entry point, requires all components
    classes/
      analyzer.rb                   # Runtime reflection via ObjectSpace
      node.rb                       # Data model for a single class/module
      graph.rb                      # Builds + serializes the relationship graph
      renderer.rb                   # Renders self-contained HTML output
      railtie.rb                    # Injects rake task into Rails
      configuration.rb              # Config object (output path, filters, etc.)
templates/
  diagram.html.erb                  # HTML template embedding D3.js
```

## Key Commands
```bash
bundle install
bundle exec rake spec               # Run test suite
bundle exec rake rails:classes      # Generate diagram (inside a Rails app)
bundle exec rubocop                 # Lint
```

## Gem Conventions

- Ruby >= 3.1, Rails >= 7.0
- No runtime dependencies beyond Rails (D3.js is embedded in template)
- Dev dependencies: rspec, rubocop, rake
- Follow rails-schema conventions for Railtie and configuration patterns
- Gemspec lives at root: `rails-classes.gemspec`

## Core Logic Notes

**Analyzer** loads classes via `Rails.application.eager_load!`, then walks
`ObjectSpace.each_object(Module)`.

For each constant it captures:
- `.superclass` → inheritance edges
- `.ancestors - [mod] - superclass_chain` → included modules
- Source file via `instance_method(:initialize).source_location` or
  `method(:new).source_location`

**Filtering** — by default exclude:
- Classes/modules without a name (anonymous)
- stdlib and gem-origin constants (detected by source path not matching `Rails.root`)
- Configurable via `Rails::Classes.configure`

**Graph JSON shape** (serialized into the HTML template):
```json
{
  "nodes": [{ "id": "User", "type": "class", "namespace": "App", "file": "app/models/user.rb" }],
  "edges": [{ "source": "User", "target": "ApplicationRecord", "type": "inherits" }]
}
```

## Configuration

Users configure via `config/initializers/rails_classes.rb`:
```ruby
Rails::Classes.configure do |c|
  c.output_path  = "tmp/rails_classes.html"
  c.include_gems = false
  c.namespaces   = []         # empty = all app code
  c.exclude      = ["ApplicationRecord", "ApplicationController"]
end
```

## HTML Output

- Single `.html` file, no external dependencies at runtime
- D3.js bundled inline (CDN during dev, inlined for release builds)
- Two layout modes: force-directed (default) and tree hierarchy
- Edge styles: solid = inherits, dashed = include, dotted = extend
- Features: zoom/pan, namespace filter, search, class/module toggle,
  click node → file path shown in sidebar

## Testing Approach

- Unit test each component in isolation (Analyzer, Node, Graph, Renderer)
- Use fixture Ruby files under `spec/fixtures/` as test subjects
- Do NOT eager-load Rails in unit tests — stub `ObjectSpace` where needed
- Integration spec loads a minimal dummy Rails app under `spec/dummy/`

## Code Style

- Rubocop with default Rails Omakase config
- Prefer keyword arguments for public APIs
- All public methods must have YARD docs
