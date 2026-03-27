(function() {
  "use strict";

  var data = window.__CLASSES_DATA__;
  var config = window.__CLASSES_CONFIG__ || {};
  var nodes = data.nodes;
  var edges = data.edges;

  // State
  var selectedNode = null;
  var lastCheckedIndex = null;
  var visibleNodes = new Set(nodes.map(function(n) { return n.id; }));
  var showClasses = true;
  var showModules = true;
  var simulation;
  var zoomTransform = d3.zoomIdentity;
  var NODE_WIDTH = 160;
  var NODE_HEIGHT = 50;
  var NODE_PADDING = 8;
  var STEREOTYPE_HEIGHT = 14;

  // Namespace group colors
  var GROUP_COLORS = [
    "#2563eb", "#dc2626", "#059669", "#d97706",
    "#7c3aed", "#db2777", "#0891b2", "#4f46e5",
    "#b91c1c", "#047857", "#b45309", "#6d28d9"
  ];
  var groupColorMap = {};
  var groupIndex = 0;
  var namespaceGroupLevel = (config && config.namespace_group_level) || 1;

  function namespaceGroupKey(namespace) {
    return namespace.slice(0, namespaceGroupLevel).join("::");
  }

  nodes.forEach(function(n) {
    if (n.namespace && n.namespace.length > 0) {
      var key = namespaceGroupKey(n.namespace);
      if (!groupColorMap[key]) {
        groupColorMap[key] = GROUP_COLORS[groupIndex % GROUP_COLORS.length];
        groupIndex++;
      }
    }
  });

  // Setup SVG
  var svgEl = document.getElementById("diagram-svg");
  var svg = d3.select(svgEl);
  var defs = svg.append("defs");
  var container = svg.append("g").attr("class", "zoom-container");
  var edgeGroup = container.append("g").attr("class", "edges");
  var nodeGroup = container.append("g").attr("class", "nodes");

  // UML arrow markers
  function buildMarkers() {
    defs.selectAll("marker").remove();
    var cs = getComputedStyle(document.documentElement);
    var types = { inherits: "--edge-inherits", includes: "--edge-includes", extends: "--edge-extends", depends: "--edge-depends" };

    Object.keys(types).forEach(function(type) {
      var color = cs.getPropertyValue(types[type]).trim();
      var marker = defs.append("marker")
        .attr("id", "arrow-" + type)
        .attr("viewBox", "0 0 12 12")
        .attr("refX", 12).attr("refY", 6)
        .attr("markerWidth", 12).attr("markerHeight", 12)
        .attr("markerUnits", "userSpaceOnUse")
        .attr("orient", "auto-start-reverse");

      if (type === "inherits") {
        // UML: hollow triangle for generalization
        marker.append("path")
          .attr("d", "M 0 0 L 12 6 L 0 12 Z")
          .attr("fill", "var(--bg-primary)")
          .attr("stroke", color)
          .attr("stroke-width", 1.5);
      } else {
        // UML: open arrow for dependency/realization
        marker.append("path")
          .attr("d", "M 0 0 L 12 6 L 0 12")
          .attr("fill", "none")
          .attr("stroke", color)
          .attr("stroke-width", 1.5);
      }
    });
  }

  buildMarkers();

  // Build adjacency for focus
  var adjacency = {};
  nodes.forEach(function(n) { adjacency[n.id] = new Set(); });
  edges.forEach(function(e) {
    if (adjacency[e.source]) adjacency[e.source].add(e.target);
    if (adjacency[e.target]) adjacency[e.target].add(e.source);
  });

  // Link edges to node objects
  var nodeById = {};
  nodes.forEach(function(n) { nodeById[n.id] = n; });

  var edgeData = edges.map(function(e) {
    return { source: e.source, target: e.target, data: e };
  });

  // Force simulation — center on the visible canvas, not the full window
  var canvasEl = document.getElementById("canvas-container");
  var cx = canvasEl.clientWidth / 2;
  var cy = canvasEl.clientHeight / 2;

  simulation = d3.forceSimulation(nodes)
    .force("link", d3.forceLink(edgeData).id(function(d) { return d.id; }).distance(80))
    .force("charge", d3.forceManyBody().strength(-200))
    .force("center", d3.forceCenter(cx, cy))
    .force("x", d3.forceX(cx).strength(0.1))
    .force("y", d3.forceY(cy).strength(0.1))
    .force("collide", d3.forceCollide().radius(NODE_WIDTH / 2 + 10))
    .on("tick", ticked);

  // Draw edges
  var edgePaths = edgeGroup.selectAll("g.edge-group")
    .data(edgeData)
    .join("g")
    .attr("class", "edge-group");

  edgePaths.append("path")
    .attr("class", function(d) { return "edge-line " + d.data.type; })
    .attr("marker-end", function(d) { return "url(#arrow-" + d.data.type + ")"; });

  // Draw nodes
  var nodeGroups = nodeGroup.selectAll("g.node-group")
    .data(nodes)
    .join("g")
    .attr("class", "node-group")
    .call(d3.drag()
      .on("start", dragStarted)
      .on("drag", dragged)
      .on("end", dragEnded));

  nodeGroups.append("rect")
    .attr("class", function(d) { return "node-rect " + d.type + "-node"; })
    .attr("width", NODE_WIDTH)
    .attr("height", NODE_HEIGHT)
    .attr("x", -NODE_WIDTH / 2)
    .attr("y", -NODE_HEIGHT / 2);

  // UML: divider line between stereotype/name compartment
  nodeGroups.filter(function(d) { return d.type === "module"; })
    .append("line")
    .attr("class", "node-divider")
    .attr("x1", -NODE_WIDTH / 2)
    .attr("x2", NODE_WIDTH / 2)
    .attr("y1", -NODE_HEIGHT / 2 + STEREOTYPE_HEIGHT + 4)
    .attr("y2", -NODE_HEIGHT / 2 + STEREOTYPE_HEIGHT + 4);

  // UML: <<module>> stereotype for modules
  nodeGroups.filter(function(d) { return d.type === "module"; })
    .append("text")
    .attr("class", "node-stereotype")
    .attr("y", -NODE_HEIGHT / 2 + STEREOTYPE_HEIGHT)
    .text("\u00AB" + "module" + "\u00BB");

  nodeGroups.append("text")
    .attr("class", "node-label")
    .attr("y", function(d) { return d.type === "module" ? 8 : 0; })
    .text(function(d) {
      var parts = d.id.split("::");
      var shortName = parts[parts.length - 1];
      return shortName.length > 18 ? shortName.substring(0, 16) + "…" : shortName;
    });

  nodeGroups.on("click", function(event, d) {
    event.stopPropagation();
    if (event.shiftKey) {
      // Shift-click: range select in sidebar
      return;
    }
    selectNode(d);
  });

  nodeGroups.on("dblclick", function(event, d) {
    event.stopPropagation();
    isolateNode(d);
  });

  nodeGroups.append("title").text(function(d) { return d.id; });

  // Zoom
  var zoom = d3.zoom()
    .scaleExtent([0.1, 4])
    .on("zoom", function(event) {
      zoomTransform = event.transform;
      container.attr("transform", event.transform);
      document.getElementById("zoom-info").textContent = Math.round(event.transform.k * 100) + "%";
    });

  svg.call(zoom);

  svg.on("click", function() {
    clearSelection();
  });

  // Tick function
  function ticked() {
    edgePaths.select("path").attr("d", function(d) {
      var sx = d.source.x, sy = d.source.y;
      var tx = d.target.x, ty = d.target.y;

      // Compute edge endpoint at node boundary
      var dx = tx - sx, dy = ty - sy;
      var dist = Math.sqrt(dx * dx + dy * dy);
      if (dist === 0) return "M " + sx + " " + sy;

      var nx = dx / dist, ny = dy / dist;
      var srcX = sx + nx * (NODE_WIDTH / 2);
      var srcY = sy + ny * (NODE_HEIGHT / 2);
      var tgtX = tx - nx * (NODE_WIDTH / 2);
      var tgtY = ty - ny * (NODE_HEIGHT / 2);

      return "M " + srcX + " " + srcY + " L " + tgtX + " " + tgtY;
    });

    nodeGroups.attr("transform", function(d) {
      return "translate(" + d.x + "," + d.y + ")";
    });
  }

  // Drag handlers
  function dragStarted(event, d) {
    if (!event.active) simulation.alphaTarget(0.3).restart();
    d.fx = d.x;
    d.fy = d.y;
  }

  function dragged(event, d) {
    d.fx = event.x;
    d.fy = event.y;
  }

  function dragEnded(event, d) {
    if (!event.active) simulation.alphaTarget(0);
    d.fx = null;
    d.fy = null;
  }

  // Selection & Focus
  function selectNode(d) {
    if (selectedNode === d) {
      clearSelection();
      return;
    }
    selectedNode = d;

    // Highlight neighborhood
    var neighbors = adjacency[d.id] || new Set();

    nodeGroups.classed("highlighted", function(n) { return n.id === d.id || neighbors.has(n.id); });
    nodeGroups.classed("faded", function(n) { return n.id !== d.id && !neighbors.has(n.id); });

    edgePaths.classed("highlighted", function(e) {
      var sid = typeof e.source === "object" ? e.source.id : e.source;
      var tid = typeof e.target === "object" ? e.target.id : e.target;
      return sid === d.id || tid === d.id;
    });
    edgePaths.classed("faded", function(e) {
      var sid = typeof e.source === "object" ? e.source.id : e.source;
      var tid = typeof e.target === "object" ? e.target.id : e.target;
      return sid !== d.id && tid !== d.id;
    });

    showDetailPanel(d);
    updateSidebarActive(d.id);
  }

  function isolateNode(d) {
    var neighbors = adjacency[d.id] || new Set();
    var toShow = new Set([d.id]);
    neighbors.forEach(function(nid) { toShow.add(nid); });

    // Uncheck all, then check neighbors
    visibleNodes = toShow;
    updateVisibility();
    buildSidebar();
  }

  function clearSelection() {
    selectedNode = null;
    nodeGroups.classed("highlighted", false).classed("faded", false);
    edgePaths.classed("highlighted", false).classed("faded", false);
    closeDetailPanel();
    updateSidebarActive(null);
  }

  // Visibility
  function updateVisibility() {
    nodeGroups.style("display", function(d) {
      return visibleNodes.has(d.id) ? null : "none";
    });

    edgePaths.style("display", function(e) {
      var sid = typeof e.source === "object" ? e.source.id : e.source;
      var tid = typeof e.target === "object" ? e.target.id : e.target;
      return visibleNodes.has(sid) && visibleNodes.has(tid) ? null : "none";
    });

    simulation.alpha(0.3).restart();
  }

  // Detail panel
  function showDetailPanel(d) {
    var panel = document.getElementById("detail-panel");
    var content = document.getElementById("detail-content");
    panel.classList.add("open");

    var html = '<div class="detail-header"><h2>' + escapeHtml(d.id) + '</h2>';
    html += '<button id="detail-close" aria-label="Close">&times;</button></div>';
    html += '<div class="detail-type">' + d.type + '</div>';
    if (d.file) {
      html += '<div class="detail-file">' + escapeHtml(d.file) + '</div>';
    }

    // Find relationships
    var inheritsFrom = [];
    var inheritedBy = [];
    var includesModules = [];
    var includedBy = [];
    var extendsModules = [];
    var extendedBy = [];
    var dependsOn = [];
    var dependedBy = [];

    edges.forEach(function(e) {
      if (e.source === d.id && e.type === "inherits") inheritsFrom.push(e.target);
      if (e.target === d.id && e.type === "inherits") inheritedBy.push(e.source);
      if (e.source === d.id && e.type === "includes") includesModules.push(e.target);
      if (e.target === d.id && e.type === "includes") includedBy.push(e.source);
      if (e.source === d.id && e.type === "extends") extendsModules.push(e.target);
      if (e.target === d.id && e.type === "extends") extendedBy.push(e.source);
      if (e.source === d.id && e.type === "depends") dependsOn.push(e.target);
      if (e.target === d.id && e.type === "depends") dependedBy.push(e.source);
    });

    // Show superclass — use edge target if in graph, otherwise fall back to node metadata
    if (inheritsFrom.length) {
      html += '<h3>Inherits From</h3>';
      html += buildRelationList(inheritsFrom, "inherits");
    } else if (d.superclass) {
      html += '<h3>Inherits From</h3>';
      html += '<ul class="relation-list"><li><span class="relation-type">inherits</span>';
      html += '<span class="relation-external">' + escapeHtml(d.superclass) + '</span></li></ul>';
    }
    if (inheritedBy.length) {
      html += '<h3>Inherited By</h3>';
      html += buildRelationList(inheritedBy, "inherits");
    }
    if (includesModules.length) {
      html += '<h3>Includes</h3>';
      html += buildRelationList(includesModules, "includes");
    }
    if (includedBy.length) {
      html += '<h3>Included By</h3>';
      html += buildRelationList(includedBy, "includes");
    }
    if (extendsModules.length) {
      html += '<h3>Extends</h3>';
      html += buildRelationList(extendsModules, "extends");
    }
    if (extendedBy.length) {
      html += '<h3>Extended By</h3>';
      html += buildRelationList(extendedBy, "extends");
    }
    if (dependsOn.length) {
      html += '<h3>Depends On</h3>';
      html += buildRelationList(dependsOn, "depends");
    }
    if (dependedBy.length) {
      html += '<h3>Depended By</h3>';
      html += buildRelationList(dependedBy, "depends");
    }

    content.innerHTML = html;

    document.getElementById("detail-close").addEventListener("click", function() {
      clearSelection();
    });

    content.querySelectorAll(".relation-target").forEach(function(el) {
      el.addEventListener("click", function() {
        var targetId = this.dataset.id;
        var targetNode = nodes.find(function(n) { return n.id === targetId; });
        if (targetNode) selectNode(targetNode);
      });
    });
  }

  function buildRelationList(items, type) {
    var html = '<ul class="relation-list">';
    items.forEach(function(id) {
      html += '<li><span class="relation-type">' + type + '</span>';
      html += '<span class="relation-target" data-id="' + escapeHtml(id) + '">' + escapeHtml(id) + '</span></li>';
    });
    html += '</ul>';
    return html;
  }

  function closeDetailPanel() {
    document.getElementById("detail-panel").classList.remove("open");
  }

  function escapeHtml(str) {
    var div = document.createElement("div");
    div.appendChild(document.createTextNode(str));
    return div.innerHTML;
  }

  // Sidebar
  function buildSidebar() {
    var list = document.getElementById("model-list");
    list.innerHTML = "";

    var searchVal = document.getElementById("search-input").value.toLowerCase();

    // Group by namespace
    var groups = {};
    var ungrouped = [];

    var filtered = getFilteredNodes(searchVal);

    filtered.forEach(function(n) {
      if (n.namespace && n.namespace.length > 0) {
        var key = namespaceGroupKey(n.namespace);
        if (!groups[key]) groups[key] = [];
        groups[key].push(n);
      } else {
        ungrouped.push(n);
      }
    });

    // Render ungrouped first
    ungrouped.forEach(function(n) {
      list.appendChild(createModelItem(n, filtered));
    });

    // Render groups
    var sortedGroups = Object.keys(groups).sort();
    sortedGroups.forEach(function(key) {
      var header = document.createElement("div");
      header.className = "group-header";
      header.innerHTML = '<span class="group-toggle">▼</span>' +
        '<span class="group-color-dot" style="background:' + (groupColorMap[key] || "#888") + '"></span>' +
        '<span class="group-header-label">' + escapeHtml(key) + '</span>';

      var groupContainer = document.createElement("div");
      groupContainer.className = "group-items";

      header.addEventListener("click", function() {
        var toggle = header.querySelector(".group-toggle");
        if (groupContainer.style.display === "none") {
          groupContainer.style.display = "";
          toggle.textContent = "▼";
        } else {
          groupContainer.style.display = "none";
          toggle.textContent = "▶";
        }
      });

      groups[key].forEach(function(n) {
        groupContainer.appendChild(createModelItem(n, filtered));
      });

      list.appendChild(header);
      list.appendChild(groupContainer);
    });
  }

  function getFilteredNodes(searchVal) {
    return nodes.filter(function(n) {
      if (!showClasses && n.type === "class") return false;
      if (!showModules && n.type === "module") return false;
      if (searchVal && n.id.toLowerCase().indexOf(searchVal) === -1) return false;
      return true;
    }).sort(function(a, b) { return a.id.localeCompare(b.id); });
  }

  function createModelItem(n, allFiltered) {
    var div = document.createElement("div");
    div.className = "model-item" + (selectedNode && selectedNode.id === n.id ? " active" : "");

    var cb = document.createElement("input");
    cb.type = "checkbox";
    cb.checked = visibleNodes.has(n.id);
    cb.addEventListener("change", function(e) {
      e.stopPropagation();
      if (cb.checked) {
        visibleNodes.add(n.id);
      } else {
        visibleNodes.delete(n.id);
      }
      updateVisibility();
    });

    var nameSpan = document.createElement("span");
    nameSpan.className = "model-name";
    var parts = n.id.split("::");
    nameSpan.textContent = parts[parts.length - 1];
    nameSpan.title = n.id;

    var badge = document.createElement("span");
    badge.className = "type-badge " + (n.type === "class" ? "class-badge" : "module-badge");
    badge.textContent = n.type === "class" ? "C" : "M";

    div.appendChild(cb);
    div.appendChild(nameSpan);
    div.appendChild(badge);

    div.addEventListener("click", function(e) {
      if (e.target === cb) return;
      e.stopPropagation();
      selectNode(n);
    });

    return div;
  }

  function updateSidebarActive(activeId) {
    document.querySelectorAll(".model-item").forEach(function(item) {
      var nameEl = item.querySelector(".model-name");
      if (!nameEl) return;
      var itemId = nameEl.title;
      item.classList.toggle("active", itemId === activeId);
    });
  }

  // Search
  var searchInput = document.getElementById("search-input");
  var searchClear = document.getElementById("search-clear");

  searchInput.addEventListener("input", function() {
    searchClear.style.display = searchInput.value ? "block" : "none";
    buildSidebar();
  });

  searchClear.addEventListener("click", function() {
    searchInput.value = "";
    searchClear.style.display = "none";
    buildSidebar();
  });

  // Select/Deselect all
  document.getElementById("select-all-btn").addEventListener("click", function() {
    var searchVal = searchInput.value.toLowerCase();
    getFilteredNodes(searchVal).forEach(function(n) { visibleNodes.add(n.id); });
    updateVisibility();
    buildSidebar();
  });

  document.getElementById("deselect-all-btn").addEventListener("click", function() {
    var searchVal = searchInput.value.toLowerCase();
    getFilteredNodes(searchVal).forEach(function(n) { visibleNodes.delete(n.id); });
    updateVisibility();
    buildSidebar();
  });

  // Class/Module toggles
  document.getElementById("show-classes").addEventListener("change", function() {
    showClasses = this.checked;
    // Update visibility based on type filter
    nodes.forEach(function(n) {
      if (n.type === "class") {
        if (showClasses) visibleNodes.add(n.id);
        else visibleNodes.delete(n.id);
      }
    });
    updateVisibility();
    buildSidebar();
  });

  document.getElementById("show-modules").addEventListener("change", function() {
    showModules = this.checked;
    nodes.forEach(function(n) {
      if (n.type === "module") {
        if (showModules) visibleNodes.add(n.id);
        else visibleNodes.delete(n.id);
      }
    });
    updateVisibility();
    buildSidebar();
  });

  // Zoom controls
  document.getElementById("zoom-in-btn").addEventListener("click", function() {
    svg.transition().duration(300).call(zoom.scaleBy, 1.3);
  });

  document.getElementById("zoom-out-btn").addEventListener("click", function() {
    svg.transition().duration(300).call(zoom.scaleBy, 0.7);
  });

  document.getElementById("fit-btn").addEventListener("click", fitToScreen);

  function fitToScreen() {
    var bounds = container.node().getBBox();
    if (bounds.width === 0 || bounds.height === 0) return;

    var fullWidth = svgEl.clientWidth;
    var fullHeight = svgEl.clientHeight;
    var padding = 40;

    var scale = Math.min(
      (fullWidth - padding * 2) / bounds.width,
      (fullHeight - padding * 2) / bounds.height,
      2
    );
    var tx = fullWidth / 2 - (bounds.x + bounds.width / 2) * scale;
    var ty = fullHeight / 2 - (bounds.y + bounds.height / 2) * scale;

    svg.transition().duration(500).call(
      zoom.transform,
      d3.zoomIdentity.translate(tx, ty).scale(scale)
    );
  }

  // Theme toggle
  document.getElementById("theme-btn").addEventListener("click", function() {
    var html = document.documentElement;
    if (html.classList.contains("dark")) {
      html.classList.remove("dark");
      html.classList.add("light");
    } else if (html.classList.contains("light")) {
      html.classList.remove("light");
      html.classList.add("dark");
    } else {
      // Auto mode: detect current and toggle
      var isDark = window.matchMedia("(prefers-color-scheme: dark)").matches;
      html.classList.add(isDark ? "light" : "dark");
    }
    buildMarkers();
  });

  // Keyboard shortcuts
  document.addEventListener("keydown", function(e) {
    if (e.target.tagName === "INPUT") return;

    if (e.key === "/") {
      e.preventDefault();
      searchInput.focus();
    } else if (e.key === "Escape") {
      if (document.activeElement === searchInput) {
        searchInput.blur();
        searchInput.value = "";
        searchClear.style.display = "none";
        buildSidebar();
      } else {
        clearSelection();
      }
    } else if (e.key === "f" || e.key === "F") {
      fitToScreen();
    }
  });

  // Initial render
  buildSidebar();

  // Fit after simulation stabilizes
  simulation.on("end", function() {
    fitToScreen();
  });
})();
