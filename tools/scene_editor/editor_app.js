/**
 * Godot 3D Scene Level Designer & Object Placer
 * Standalone browser-based 3D scene editor using Three.js that exports
 * directly to Godot 4.x .tscn scene files, supports opening existing .tscn maps,
 * placing all 200+ props, rapid wall building with architectural materials, and full Undo/Redo.
 */

// --- GLOBAL STATE ---
let scene, camera, renderer, orbitControls, transformControls;
let sceneObjects = []; // Array of { id, name, type, category, kind, mesh, base_size, extra: {} }
let selectedObject = null;
let catalog = [];
let materials = {};
let snapEnabled = true;
const GRID_SNAP = 1.0;
const ROT_SNAP = Math.PI / 12; // 15 degrees

let placementPendingItem = null;

// --- UNDO / REDO HISTORY STACK ---
const MAX_HISTORY = 50;
let undoStack = [];
let redoStack = [];
let isUndoingOrRedoing = false;

function recordHistory() {
  if (isUndoingOrRedoing) return;
  const snapshot = serializeSceneState();
  undoStack.push(snapshot);
  if (undoStack.length > MAX_HISTORY) {
    undoStack.shift();
  }
  redoStack = []; // Clear redo on new action
  updateUndoRedoUI();
}

function undo() {
  if (undoStack.length === 0) return;
  isUndoingOrRedoing = true;
  const currentSnapshot = serializeSceneState();
  redoStack.push(currentSnapshot);

  const prevSnapshot = undoStack.pop();
  restoreSceneState(prevSnapshot);
  isUndoingOrRedoing = false;
  updateUndoRedoUI();
}

function redo() {
  if (redoStack.length === 0) return;
  isUndoingOrRedoing = true;
  const currentSnapshot = serializeSceneState();
  undoStack.push(currentSnapshot);

  const nextSnapshot = redoStack.pop();
  restoreSceneState(nextSnapshot);
  isUndoingOrRedoing = false;
  updateUndoRedoUI();
}

function updateUndoRedoUI() {
  const btnUndo = document.getElementById("btn-undo");
  const btnRedo = document.getElementById("btn-redo");
  if (btnUndo) btnUndo.disabled = (undoStack.length === 0);
  if (btnRedo) btnRedo.disabled = (redoStack.length === 0);
}

function serializeSceneState() {
  return JSON.stringify({
    objects: sceneObjects.map(obj => ({
      id: obj.id,
      name: obj.name,
      type: obj.type,
      category: obj.category,
      kind: obj.kind,
      asset_id: obj.asset_id,
      base_size: obj.base_size,
      position: { x: obj.mesh.position.x, y: obj.mesh.position.y, z: obj.mesh.position.z },
      rotation: { y: obj.mesh.rotation.y },
      scale: { x: obj.mesh.scale.x, y: obj.mesh.scale.y, z: obj.mesh.scale.z },
      extra: obj.extra
    })),
    selectedId: selectedObject ? selectedObject.id : null
  });
}

function restoreSceneState(stateStr) {
  try {
    const data = JSON.parse(stateStr);
    clearSceneInternal();

    data.objects.forEach(obj => {
      const itemDef = catalog.find(c => c.id === obj.asset_id) || {
        id: obj.asset_id,
        name: obj.name,
        category: obj.category,
        type: obj.type,
        kind: obj.kind,
        size: obj.base_size,
        color: "#888888",
        extra: obj.extra
      };
      const placed = createObjectMesh(itemDef, obj.position, obj.rotation ? obj.rotation.y : 0, obj.scale);
      placed.id = obj.id;
      placed.name = obj.name;
      placed.extra = obj.extra || {};
      sceneObjects.push(placed);
    });

    updateOutliner();
    if (data.selectedId) {
      const found = sceneObjects.find(o => o.id === data.selectedId);
      selectObject(found || null);
    } else {
      selectObject(null);
    }
  } catch (e) {
    console.error("Failed to restore scene state:", e);
  }
}

// --- INITIAL BUILT-IN TEMPLATES: WALLS, CHARACTERS, TRIGGERS ---
const BUILTIN_ITEMS = [
  // STREAMLINED WALLS & ARCHITECTURAL ELEMENTS
  { id: "wall_short", name: "Wall Segment (3m)", category: "walls", type: "wall", kind: "concrete", size: [3.0, 3.2, 0.25], color: "#7f7f7a", icon: "🧱", extra: { material: "concrete" } },
  { id: "wall_medium", name: "Wall Segment (6m)", category: "walls", type: "wall", kind: "concrete", size: [6.0, 3.2, 0.25], color: "#7f7f7a", icon: "🧱", extra: { material: "concrete" } },
  { id: "wall_long", name: "Wall Segment (12m)", category: "walls", type: "wall", kind: "concrete", size: [12.0, 3.2, 0.25], color: "#7f7f7a", icon: "🧱", extra: { material: "concrete" } },
  { id: "wall_brick_6m", name: "Red Brick Wall (6m)", category: "walls", type: "wall", kind: "brick", size: [6.0, 3.2, 0.25], color: "#704738", icon: "🧱", extra: { material: "brick" } },
  { id: "wall_plaster_6m", name: "Plaster Wall (6m)", category: "walls", type: "wall", kind: "plaster", size: [6.0, 3.2, 0.2], color: "#a39980", icon: "🧱", extra: { material: "plaster" } },
  { id: "wall_wood_6m", name: "Wood Plank Wall (6m)", category: "walls", type: "wall", kind: "wood", size: [6.0, 3.2, 0.2], color: "#634c38", icon: "🪵", extra: { material: "wood" } },
  { id: "wall_doorway", name: "Wall with Doorway (6m)", category: "walls", type: "wall", kind: "concrete", size: [6.0, 3.2, 0.25], color: "#7f7f7a", icon: "🚪", extra: { material: "concrete", has_doorway: true } },
  { id: "wall_window", name: "Wall with Window (6m)", category: "walls", type: "wall", kind: "concrete", size: [6.0, 3.2, 0.25], color: "#7f7f7a", icon: "🪟", extra: { material: "concrete", has_window: true } },
  { id: "room_floor_slab", name: "Floor Slab (8x8m)", category: "walls", type: "floor", kind: "concrete", size: [8.0, 0.2, 8.0], color: "#575957", icon: "⬜", extra: { material: "concrete" } },
  { id: "room_ceiling_slab", name: "Ceiling Slab (8x8m)", category: "walls", type: "floor", kind: "plaster", size: [8.0, 0.2, 8.0], color: "#b8b8b0", icon: "⬛", extra: { material: "plaster" } },
  { id: "structural_column", name: "Concrete Pillar Column", category: "walls", type: "wall", kind: "concrete", size: [0.6, 3.2, 0.6], color: "#7f7f7a", icon: "🏛️", extra: { material: "concrete" } },

  // CHARACTERS / ENEMIES / NPCS
  { id: "char_scavenger", name: "Scavenger NPC", category: "characters", type: "character", kind: "scavenger", size: [0.6, 1.8, 0.6], color: "#44aa55", icon: "👤", extra: { squad_id: "scav_alpha", chance: 1.0, rest: false, territory: 15.0 } },
  { id: "char_runner", name: "Infected Runner", category: "characters", type: "character", kind: "runner", size: [0.5, 1.7, 0.5], color: "#dd4444", icon: "🧟", extra: { chance: 1.0, squad_id: "" } },
  { id: "char_stalker", name: "Infected Stalker", category: "characters", type: "character", kind: "stalker", size: [0.6, 1.8, 0.6], color: "#cc2266", icon: "🦇", extra: { chance: 0.8, squad_id: "" } },
  { id: "char_brute", name: "Infected Brute", category: "characters", type: "character", kind: "brute", size: [1.2, 2.3, 1.0], color: "#882222", icon: "👹", extra: { chance: 0.5, squad_id: "" } },
  { id: "char_collector", name: "The Collector (Boss)", category: "characters", type: "character", kind: "collector", size: [0.9, 2.1, 0.8], color: "#ffaa00", icon: "👑", extra: { squad_id: "boss", chance: 1.0 } },
  { id: "char_deer", name: "Wild Deer / Animal", category: "characters", type: "character", kind: "deer", size: [0.8, 1.5, 1.8], color: "#aa8855", icon: "🦌", extra: { chance: 0.7 } },

  // TRIGGERS, DOORS & INTERACTABLES
  { id: "trig_locked_door", name: "Locked Door Trigger", category: "triggers", type: "door", kind: "metal_door", size: [1.2, 2.2, 0.2], color: "#e5c07b", icon: "🚪", extra: { key_id: "key_office_a", material: "metal", open: false } },
  { id: "trig_wood_door", name: "Wooden Hinged Door", category: "triggers", type: "door", kind: "wood_door", size: [1.15, 2.04, 0.15], color: "#d19a66", icon: "🚪", extra: { key_id: "", material: "wood", open: false } },
  { id: "trig_script_area", name: "Script / Event Trigger Box", category: "triggers", type: "trigger", kind: "event_trigger", size: [3.0, 2.5, 3.0], color: "#61afef", icon: "⚡", extra: { event_name: "on_player_enter", one_shot: true } },
  { id: "trig_extraction", name: "Extraction Zone", category: "triggers", type: "extraction", kind: "extract_beacon", size: [6.0, 1.0, 6.0], color: "#98c379", icon: "🚁", extra: { title: "Helipad Extract", countdown: 15.0, noise_radius: 50.0, needs_power: false } },
  { id: "trig_insertion", name: "Player Spawn / Ingress", category: "triggers", type: "insertion", kind: "player_spawn", size: [1.0, 2.0, 1.0], color: "#56b6c2", icon: "🏁", extra: { spawn_id: "spawn_gate_a" } },
  { id: "trig_switchgear", name: "Power Switchgear", category: "triggers", type: "switchgear", kind: "switchgear_panel", size: [2.0, 2.0, 0.6], color: "#e5c07b", icon: "🔌", extra: { unlocks_power: true } },
  { id: "trig_loot_container", name: "Searchable Loot Crate", category: "containers", type: "container", kind: "crate", size: [1.2, 1.0, 1.2], color: "#e5c07b", icon: "📦", extra: { label: "Military Crate", table: "weapon_crate" } },

  // BUILDINGS & SHELLS
  { id: "bld_warehouse", name: "Warehouse Shell", category: "buildings", type: "building", kind: "warehouse", size: [18.0, 6.0, 24.0], color: "#4b5263", icon: "🏭", extra: { title: "Storage Depot B" } },
  { id: "bld_office", name: "Office Facility", category: "buildings", type: "building", kind: "office_building", size: [14.0, 7.0, 16.0], color: "#5c6370", icon: "🏢", extra: { title: "Admin HQ" } },
  { id: "bld_guard_shack", name: "Guard Checkpoint Shack", category: "buildings", type: "building", kind: "guard_shack", size: [4.0, 3.0, 4.0], color: "#687182", icon: "🏠", extra: { title: "Checkpoint 1" } },
  { id: "bld_shipping_container", name: "Shipping Container (40ft)", category: "buildings", type: "building", kind: "shipping_container", size: [2.4, 2.6, 6.0], color: "#c678dd", icon: "🚢", extra: {} }
];

// --- INITIALIZE APPLICATION ---
window.addEventListener("DOMContentLoaded", async () => {
  initThree();
  await loadMaterials();
  await loadCatalog();
  setupUI();
  setupEvents();
  animate();
});

// --- THREE.JS SETUP ---
function initThree() {
  const container = document.getElementById("viewport-container");
  const canvas = document.getElementById("viewport");

  scene = new THREE.Scene();
  scene.background = new THREE.Color(0x14161b);
  scene.fog = new THREE.FogExp2(0x14161b, 0.008);

  camera = new THREE.PerspectiveCamera(55, container.clientWidth / container.clientHeight, 0.1, 1000);
  camera.position.set(25, 20, 25);

  renderer = new THREE.WebGLRenderer({ canvas: canvas, antialias: true, powerPreference: "high-performance" });
  renderer.setSize(container.clientWidth, container.clientHeight);
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;

  orbitControls = new THREE.OrbitControls(camera, renderer.domElement);
  orbitControls.enableDamping = true;
  orbitControls.dampingFactor = 0.08;
  orbitControls.target.set(0, 0, 0);
  orbitControls.maxPolarAngle = Math.PI / 2 + 0.05;

  transformControls = new THREE.TransformControls(camera, renderer.domElement);
  transformControls.size = 0.75;
  transformControls.setTranslationSnap(GRID_SNAP);
  transformControls.setRotationSnap(ROT_SNAP);

  transformControls.addEventListener("dragging-changed", (event) => {
    orbitControls.enabled = !event.value;
    if (event.value) {
      recordHistory();
    } else {
      if (selectedObject) {
        updateInspectorValues();
      }
    }
  });
  scene.add(transformControls);

  const ambientLight = new THREE.AmbientLight(0xdde2eb, 0.55);
  scene.add(ambientLight);

  const dirLight = new THREE.DirectionalLight(0xfff8ee, 0.9);
  dirLight.position.set(40, 60, 25);
  dirLight.castShadow = true;
  dirLight.shadow.mapSize.width = 2048;
  dirLight.shadow.mapSize.height = 2048;
  dirLight.shadow.camera.near = 0.5;
  dirLight.shadow.camera.far = 180;
  const d = 40;
  dirLight.shadow.camera.left = -d;
  dirLight.shadow.camera.right = d;
  dirLight.shadow.camera.top = d;
  dirLight.shadow.camera.bottom = -d;
  scene.add(dirLight);

  const gridHelper = new THREE.GridHelper(120, 120, 0x61afef, 0x2f343e);
  gridHelper.position.y = 0.001;
  scene.add(gridHelper);

  const groundGeo = new THREE.PlaneGeometry(300, 300);
  const groundMat = new THREE.MeshStandardMaterial({ color: 0x181a1f, roughness: 0.9, metalness: 0.1 });
  const groundMesh = new THREE.Mesh(groundGeo, groundMat);
  groundMesh.rotation.x = -Math.PI / 2;
  groundMesh.receiveShadow = true;
  scene.add(groundMesh);

  window.addEventListener("resize", onWindowResize);
}

function onWindowResize() {
  const container = document.getElementById("viewport-container");
  camera.aspect = container.clientWidth / container.clientHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(container.clientWidth, container.clientHeight);
}

function animate() {
  requestAnimationFrame(animate);
  orbitControls.update();
  renderer.render(scene, camera);
}

// --- LOAD MATERIALS & CATALOG ---
async function loadMaterials() {
  try {
    const res = await fetch("materials.json");
    if (res.ok) {
      materials = await res.json();
    }
  } catch (e) {
    console.warn("Could not load materials.json, using defaults:", e);
    materials = {
      "concrete": { name: "Concrete", color: "#7f7f7a", roughness: 0.92, metalness: 0.0 },
      "brick": { name: "Red Brick", color: "#704738", roughness: 0.95, metalness: 0.0 },
      "plaster": { name: "Plaster / Drywall", color: "#a39980", roughness: 0.95, metalness: 0.0 },
      "wood": { name: "Weathered Wood", color: "#634c38", roughness: 0.9, metalness: 0.0 },
      "metal_grey": { name: "Grey Steel", color: "#5e6369", roughness: 0.65, metalness: 0.6 }
    };
  }

  const matSelect = document.getElementById("ins-wall-material");
  if (matSelect) {
    matSelect.innerHTML = "";
    Object.keys(materials).forEach(key => {
      const opt = document.createElement("option");
      opt.value = key;
      opt.textContent = materials[key].name || key;
      matSelect.appendChild(opt);
    });
  }
}

async function loadCatalog() {
  catalog = [...BUILTIN_ITEMS];
  try {
    const res = await fetch("catalog_items.json");
    if (res.ok) {
      const extraItems = await res.json();
      extraItems.forEach(item => {
        if (!catalog.some(c => c.id === item.id)) {
          if (!item.icon) {
            let icon = "📦";
            if (item.category === "nature") icon = "🌲";
            else if (item.category === "vehicles") icon = "🚗";
            else if (item.category === "streets") icon = "🚧";
            else if (item.category === "containers") icon = "🧰";
            else if (item.category === "military") icon = "🛡️";
            else if (item.category === "medical") icon = "💉";
            else if (item.category === "industrial") icon = "⚙️";
            else if (item.category === "interiors") icon = "🛋️";
            item.icon = icon;
          }
          item.extra = item.extra || {};
          catalog.push(item);
        }
      });
    }
  } catch (e) {
    console.warn("Using built-in catalog items only:", e);
  }
  renderPalette();
}

// --- PALETTE UI RENDERING ---
function renderPalette(categoryFilter = "all", searchQuery = "") {
  const list = document.getElementById("palette-list");
  list.innerHTML = "";

  const filtered = catalog.filter(item => {
    const matchCat = (categoryFilter === "all") || (item.category === categoryFilter);
    const matchSearch = item.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
                        item.kind.toLowerCase().includes(searchQuery.toLowerCase()) ||
                        item.category.toLowerCase().includes(searchQuery.toLowerCase());
    return matchCat && matchSearch;
  });

  document.getElementById("palette-count").innerText = `${filtered.length} items`;

  filtered.forEach(item => {
    const card = document.createElement("div");
    card.className = "item-card";
    if (placementPendingItem && placementPendingItem.id === item.id) {
      card.classList.add("selected");
    }
    card.innerHTML = `
      <div class="item-icon" style="background:${item.color}22; border-color:${item.color}66;">${item.icon || "📦"}</div>
      <div class="item-name">${item.name}</div>
      <div class="item-tag">${item.category}</div>
    `;
    card.addEventListener("click", () => {
      document.querySelectorAll(".item-card").forEach(c => c.classList.remove("selected"));
      recordHistory();
      placeItemInScene(item);
    });
    list.appendChild(card);
  });
}

// --- 3D MESH GENERATION ---
function createObjectMesh(item, pos = null, rot = 0, scale = null) {
  const size = item.size || [1, 1, 1];
  let geom;

  if (item.type === "character") {
    geom = new THREE.CapsuleGeometry ? new THREE.CapsuleGeometry(size[0] * 0.4, size[1] * 0.6, 8, 16) : new THREE.CylinderGeometry(size[0] * 0.4, size[0] * 0.4, size[1], 16);
  } else if (item.type === "door") {
    geom = new THREE.BoxGeometry(size[0], size[1], size[2]);
  } else if (item.type === "wall" || item.type === "floor") {
    geom = new THREE.BoxGeometry(size[0], size[1], size[2]);
  } else if (item.category === "nature" && item.id.includes("tree")) {
    geom = new THREE.ConeGeometry(size[0] * 1.5, size[1], 8);
  } else if (item.category === "nature" && item.id.includes("rock")) {
    geom = new THREE.DodecahedronGeometry(size[0] * 0.7, 1);
  } else {
    geom = new THREE.BoxGeometry(size[0], size[1], size[2]);
  }

  let matColor = item.color || "#888888";
  let roughness = 0.75;
  let metalness = 0.15;

  if (item.extra && item.extra.material && materials[item.extra.material]) {
    const matDef = materials[item.extra.material];
    matColor = matDef.color || matColor;
    roughness = matDef.roughness !== undefined ? matDef.roughness : roughness;
    metalness = matDef.metalness !== undefined ? matDef.metalness : metalness;
  }

  const mat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(matColor),
    roughness: roughness,
    metalness: metalness
  });

  const mesh = new THREE.Mesh(geom, mat);
  mesh.castShadow = true;
  mesh.receiveShadow = true;

  if (!pos) {
    const target = orbitControls.target;
    mesh.position.set(
      Math.round(target.x / GRID_SNAP) * GRID_SNAP,
      size[1] * 0.5,
      Math.round(target.z / GRID_SNAP) * GRID_SNAP
    );
  } else {
    mesh.position.set(pos.x, pos.y, pos.z);
  }

  mesh.rotation.y = rot;
  if (scale) {
    mesh.scale.set(scale.x, scale.y, scale.z);
  }

  scene.add(mesh);

  const objData = {
    id: "obj_" + Date.now() + "_" + Math.floor(Math.random() * 10000),
    name: item.name + " " + (sceneObjects.length + 1),
    type: item.type,
    category: item.category,
    kind: item.kind,
    asset_id: item.id,
    base_size: size,
    mesh: mesh,
    extra: JSON.parse(JSON.stringify(item.extra || {}))
  };

  mesh.userData = objData;
  return objData;
}

function placeItemInScene(item, pos = null, rot = 0, scale = null) {
  const objData = createObjectMesh(item, pos, rot, scale);
  sceneObjects.push(objData);
  selectObject(objData);
  updateOutliner();
  return objData;
}

// --- SELECTION & GIZMOS ---
function selectObject(objData) {
  selectedObject = objData;
  if (objData) {
    transformControls.attach(objData.mesh);
  } else {
    transformControls.detach();
  }
  updateInspector();
  updateOutlinerSelection();
}

function updateOutlinerSelection() {
  document.querySelectorAll(".outliner-item").forEach(item => {
    if (selectedObject && item.dataset.id === selectedObject.id) {
      item.classList.add("selected");
    } else {
      item.classList.remove("selected");
    }
  });
}

function updateOutliner() {
  const list = document.getElementById("outliner-list");
  list.innerHTML = "";
  document.getElementById("scene-count").innerText = `${sceneObjects.length} objects`;

  sceneObjects.forEach(obj => {
    const item = document.createElement("div");
    item.className = "outliner-item";
    item.dataset.id = obj.id;
    if (selectedObject && selectedObject.id === obj.id) {
      item.classList.add("selected");
    }
    item.innerHTML = `
      <span>${obj.name}</span>
      <span style="font-size: 10px; color: #5c6370;">${obj.type}</span>
    `;
    item.addEventListener("click", () => selectObject(obj));
    list.appendChild(item);
  });
}

// --- PROPERTY INSPECTOR ---
function updateInspector() {
  const emptyView = document.getElementById("inspector-empty");
  const formView = document.getElementById("inspector-form");

  if (!selectedObject) {
    emptyView.style.display = "block";
    formView.style.display = "none";
    return;
  }

  emptyView.style.display = "none";
  formView.style.display = "flex";

  document.getElementById("ins-name").value = selectedObject.name;
  document.getElementById("ins-kind").value = selectedObject.kind;
  document.getElementById("ins-type").value = `${selectedObject.type} (${selectedObject.category})`;

  updateInspectorValues();
  renderWallProperties();
  renderExtraProperties();
}

function updateInspectorValues() {
  if (!selectedObject) return;
  const p = selectedObject.mesh.position;
  const r = selectedObject.mesh.rotation;
  const s = selectedObject.mesh.scale;

  document.getElementById("ins-pos-x").value = p.x.toFixed(2);
  document.getElementById("ins-pos-y").value = p.y.toFixed(2);
  document.getElementById("ins-pos-z").value = p.z.toFixed(2);

  document.getElementById("ins-rot-y").value = Math.round(r.y * (180 / Math.PI));

  document.getElementById("ins-scale-x").value = s.x.toFixed(2);
  document.getElementById("ins-scale-y").value = s.y.toFixed(2);
  document.getElementById("ins-scale-z").value = s.z.toFixed(2);
}

function renderWallProperties() {
  const wallProps = document.getElementById("ins-wall-props");
  if (!selectedObject || (selectedObject.type !== "wall" && selectedObject.type !== "floor")) {
    wallProps.style.display = "none";
    return;
  }

  wallProps.style.display = "flex";
  const matSelect = document.getElementById("ins-wall-material");
  const curMat = (selectedObject.extra && selectedObject.extra.material) ? selectedObject.extra.material : "concrete";
  matSelect.value = curMat;

  matSelect.onchange = () => {
    recordHistory();
    const newMatKey = matSelect.value;
    if (!selectedObject.extra) selectedObject.extra = {};
    selectedObject.extra.material = newMatKey;

    if (materials[newMatKey]) {
      const def = materials[newMatKey];
      selectedObject.mesh.material.color = new THREE.Color(def.color);
      selectedObject.mesh.material.roughness = def.roughness;
      selectedObject.mesh.material.metalness = def.metalness;
      selectedObject.kind = newMatKey;
      document.getElementById("ins-kind").value = newMatKey;
    }
  };
}

function renderExtraProperties() {
  const container = document.getElementById("ins-extra-props");
  container.innerHTML = "";
  if (!selectedObject || !selectedObject.extra) return;

  const extra = selectedObject.extra;

  if (selectedObject.type === "door") {
    container.innerHTML += `
      <div class="prop-group">
        <span class="prop-label">Key ID (Unlock Requirement)</span>
        <div class="prop-row">
          <input type="text" id="extra-key-id" value="${extra.key_id || ''}" placeholder="e.g. key_office_a">
        </div>
      </div>
      <div class="prop-group">
        <span class="prop-label">Door Material</span>
        <div class="prop-row">
          <select id="extra-door-mat">
            <option value="wood" ${extra.material === 'wood' ? 'selected' : ''}>Wood</option>
            <option value="metal" ${extra.material === 'metal' ? 'selected' : ''}>Metal</option>
          </select>
        </div>
      </div>
    `;
  } else if (selectedObject.type === "character") {
    container.innerHTML += `
      <div class="prop-group">
        <span class="prop-label">Squad ID</span>
        <div class="prop-row">
          <input type="text" id="extra-squad" value="${extra.squad_id || ''}" placeholder="scav_patrol_1">
        </div>
      </div>
      <div class="prop-group">
        <span class="prop-label">Spawn Probability (0.0 - 1.0)</span>
        <div class="prop-row">
          <input type="number" step="0.1" min="0" max="1" id="extra-chance" value="${extra.chance !== undefined ? extra.chance : 1.0}">
        </div>
      </div>
    `;
  } else if (selectedObject.type === "container") {
    container.innerHTML += `
      <div class="prop-group">
        <span class="prop-label">Container Label</span>
        <div class="prop-row">
          <input type="text" id="extra-label" value="${extra.label || 'Crate'}">
        </div>
      </div>
      <div class="prop-group">
        <span class="prop-label">Loot Table</span>
        <div class="prop-row">
          <input type="text" id="extra-table" value="${extra.table || 'crate'}">
        </div>
      </div>
    `;
  } else if (selectedObject.type === "extraction") {
    container.innerHTML += `
      <div class="prop-group">
        <span class="prop-label">Extract Title</span>
        <div class="prop-row">
          <input type="text" id="extra-title" value="${extra.title || 'Extraction'}">
        </div>
      </div>
      <div class="prop-group">
        <span class="prop-label">Hold Countdown (seconds)</span>
        <div class="prop-row">
          <input type="number" id="extra-countdown" value="${extra.countdown || 15}">
        </div>
      </div>
    `;
  } else if (selectedObject.type === "trigger") {
    container.innerHTML += `
      <div class="prop-group">
        <span class="prop-label">Event Script Signal</span>
        <div class="prop-row">
          <input type="text" id="extra-event" value="${extra.event_name || 'on_player_enter'}">
        </div>
      </div>
    `;
  }

  container.querySelectorAll("input, select").forEach(el => {
    el.addEventListener("input", () => {
      if (document.getElementById("extra-key-id")) extra.key_id = document.getElementById("extra-key-id").value;
      if (document.getElementById("extra-door-mat")) extra.material = document.getElementById("extra-door-mat").value;
      if (document.getElementById("extra-squad")) extra.squad_id = document.getElementById("extra-squad").value;
      if (document.getElementById("extra-chance")) extra.chance = parseFloat(document.getElementById("extra-chance").value);
      if (document.getElementById("extra-label")) extra.label = document.getElementById("extra-label").value;
      if (document.getElementById("extra-table")) extra.table = document.getElementById("extra-table").value;
      if (document.getElementById("extra-title")) extra.title = document.getElementById("extra-title").value;
      if (document.getElementById("extra-countdown")) extra.countdown = parseFloat(document.getElementById("extra-countdown").value);
      if (document.getElementById("extra-event")) extra.event_name = document.getElementById("extra-event").value;
    });
  });
}

// --- OPEN EXISTING MAPS (.TSCN & .JSON) ---
function openMapFile(file) {
  const reader = new FileReader();
  reader.onload = (e) => {
    const text = e.target.result;
    recordHistory();
    if (file.name.endsWith(".json")) {
      loadSceneJSON(text);
    } else {
      parseAndLoadTscnMap(text, file.name);
    }
  };
  reader.readAsText(file);
}

/**
 * Intelligent Godot .tscn map parser.
 * Reads ExtResource headers, [node] declarations, Transform3D matrices,
 * kind, label, table, squad_id, key_id, material, and reconstructs 3D level in the editor!
 */
function parseAndLoadTscnMap(tscnText, fileName) {
  clearSceneInternal();

  const lines = tscnText.split(/\r?\n/);
  const extResources = {};
  let currentNode = null;
  const parsedNodes = [];

  for (let i = 0; i < lines.length; i++) {
    const line = lines[i].trim();

    if (line.startsWith("[ext_resource")) {
      const pathMatch = line.match(/path="([^"]+)"/);
      const idMatch = line.match(/id="([^"]+)"/);
      if (pathMatch && idMatch) {
        extResources[idMatch[1]] = pathMatch[1];
      }
      continue;
    }

    if (line.startsWith("[node")) {
      if (currentNode) {
        parsedNodes.push(currentNode);
      }
      const nameMatch = line.match(/name="([^"]+)"/);
      const typeMatch = line.match(/type="([^"]+)"/);
      const parentMatch = line.match(/parent="([^"]+)"/);
      currentNode = {
        name: nameMatch ? nameMatch[1] : "Node3D",
        type: typeMatch ? typeMatch[1] : "Node3D",
        parent: parentMatch ? parentMatch[1] : null,
        props: {}
      };
      continue;
    }

    if (currentNode && line.includes("=")) {
      const eqIdx = line.indexOf("=");
      const key = line.substring(0, eqIdx).trim();
      const val = line.substring(eqIdx + 1).trim();
      currentNode.props[key] = val;
    }
  }

  if (currentNode) {
    parsedNodes.push(currentNode);
  }

  let loadedCount = 0;

  parsedNodes.forEach(n => {
    if (n.parent === null && !n.props["script"] && !n.props["transform"]) {
      return;
    }

    const scriptRef = n.props["script"] || "";
    let scriptPath = "";
    const resIdMatch = scriptRef.match(/ExtResource\("([^"]+)"\)/);
    if (resIdMatch && extResources[resIdMatch[1]]) {
      scriptPath = extResources[resIdMatch[1]];
    }

    const pos = { x: 0, y: 0, z: 0 };
    let rotY = 0;
    const scale = { x: 1, y: 1, z: 1 };

    if (n.props["transform"]) {
      const m = n.props["transform"].match(/Transform3D\(([^)]+)\)/);
      if (m) {
        const parts = m[1].split(",").map(p => parseFloat(p.trim()));
        if (parts.length >= 12) {
          pos.x = parts[9] || 0;
          pos.y = parts[10] || 0;
          pos.z = parts[11] || 0;

          rotY = Math.atan2(parts[2], parts[8]) || 0;

          const sx = Math.sqrt(parts[0]*parts[0] + parts[1]*parts[1] + parts[2]*parts[2]);
          const sy = Math.sqrt(parts[3]*parts[3] + parts[4]*parts[4] + parts[5]*parts[5]);
          const sz = Math.sqrt(parts[6]*parts[6] + parts[7]*parts[7] + parts[8]*parts[8]);
          if (sx > 0.01) scale.x = sx;
          if (sy > 0.01) scale.y = sy;
          if (sz > 0.01) scale.z = sz;
        }
      }
    }

    let itemType = "prop";
    let kind = (n.props["kind"] || "").replace(/['"]/g, "");
    let category = "props";
    const extra = {};

    if (scriptPath.includes("map_spawn")) {
      itemType = "character";
      category = "characters";
      const kindsMatch = (n.props["kinds"] || "").match(/\["([^"]+)"\]/);
      kind = kindsMatch ? kindsMatch[1] : "runner";
      if (n.props["squad_id"]) extra.squad_id = n.props["squad_id"].replace(/['"]/g, "");
      if (n.props["chance"]) extra.chance = parseFloat(n.props["chance"]);
    } else if (scriptPath.includes("map_door")) {
      itemType = "door";
      category = "triggers";
      kind = "metal_door";
      if (n.props["material"]) extra.material = n.props["material"].replace(/['"]/g, "");
      if (n.props["key_id"]) extra.key_id = n.props["key_id"].replace(/['"]/g, "");
    } else if (scriptPath.includes("map_container")) {
      itemType = "container";
      category = "containers";
      if (n.props["label"]) extra.label = n.props["label"].replace(/['"]/g, "");
      if (n.props["table"]) extra.table = n.props["table"].replace(/['"]/g, "");
    } else if (scriptPath.includes("map_extraction")) {
      itemType = "extraction";
      category = "triggers";
      kind = "extract_beacon";
      if (n.props["title"]) extra.title = n.props["title"].replace(/['"]/g, "");
      if (n.props["countdown"]) extra.countdown = parseFloat(n.props["countdown"]);
    } else if (scriptPath.includes("map_insertion")) {
      itemType = "insertion";
      category = "triggers";
      kind = "player_spawn";
      extra.spawn_id = (n.props["id"] || "spawn").replace(/['"]/g, "");
    } else if (scriptPath.includes("map_switchgear")) {
      itemType = "switchgear";
      category = "triggers";
      kind = "switchgear_panel";
    }

    const cleanKind = kind.split("#")[0];
    let matchedDef = catalog.find(c => c.kind === cleanKind || c.id === cleanKind);
    if (!matchedDef) {
      matchedDef = {
        id: cleanKind || "prop_" + loadedCount,
        name: n.name,
        category: category,
        type: itemType,
        kind: kind || "prop",
        size: [1.5, 1.2, 1.5],
        color: "#777788",
        extra: extra
      };
    }

    const placed = createObjectMesh(matchedDef, pos, rotY, scale);
    placed.name = n.name;
    placed.extra = Object.assign({}, matchedDef.extra || {}, extra);
    sceneObjects.push(placed);
    loadedCount++;
  });

  updateOutliner();
  if (sceneObjects.length > 0) {
    selectObject(sceneObjects[0]);
    focusSelected();
  }
  alert(`Successfully opened map '${fileName}': loaded ${loadedCount} objects into 3D scene!`);
}

// --- GODOT .TSCN SCENE GENERATOR ---
function exportSceneJSON() {
  const data = {
    version: 1,
    generator: "Godot 3D Scene Designer",
    created: new Date().toISOString(),
    objects: sceneObjects.map(obj => ({
      id: obj.id,
      name: obj.name,
      type: obj.type,
      category: obj.category,
      kind: obj.kind,
      asset_id: obj.asset_id,
      base_size: obj.base_size,
      position: { x: obj.mesh.position.x, y: obj.mesh.position.y, z: obj.mesh.position.z },
      rotation: { y: obj.mesh.rotation.y },
      scale: { x: obj.mesh.scale.x, y: obj.mesh.scale.y, z: obj.mesh.scale.z },
      extra: obj.extra
    }))
  };
  return JSON.stringify(data, null, 2);
}

function loadSceneJSON(jsonText) {
  try {
    const data = typeof jsonText === "string" ? JSON.parse(jsonText) : jsonText;
    clearSceneInternal();

    if (Array.isArray(data.objects)) {
      data.objects.forEach(obj => {
        const itemDef = catalog.find(c => c.id === obj.asset_id) || {
          id: obj.asset_id,
          name: obj.name,
          category: obj.category,
          type: obj.type,
          kind: obj.kind,
          size: obj.base_size,
          color: "#888888",
          extra: obj.extra
        };
        const placed = createObjectMesh(itemDef, obj.position, obj.rotation ? obj.rotation.y : 0, obj.scale);
        placed.id = obj.id;
        placed.name = obj.name;
        placed.extra = obj.extra || {};
        sceneObjects.push(placed);
      });
    }
    updateOutliner();
    selectObject(sceneObjects[0] || null);
  } catch (err) {
    alert("Error parsing scene JSON: " + err.message);
  }
}

function clearSceneInternal() {
  sceneObjects.forEach(obj => {
    scene.remove(obj.mesh);
    if (obj.mesh.geometry) obj.mesh.geometry.dispose();
    if (obj.mesh.material) obj.mesh.material.dispose();
  });
  sceneObjects = [];
  selectObject(null);
  updateOutliner();
}

function clearScene() {
  recordHistory();
  clearSceneInternal();
}

// --- SETUP EVENT LISTENERS & UI ---
function setupUI() {
  document.getElementById("btn-undo").addEventListener("click", undo);
  document.getElementById("btn-redo").addEventListener("click", redo);

  document.querySelectorAll(".category-tab").forEach(tab => {
    tab.addEventListener("click", () => {
      document.querySelectorAll(".category-tab").forEach(t => t.classList.remove("active"));
      tab.classList.add("active");
      const search = document.getElementById("palette-search").value;
      renderPalette(tab.dataset.cat, search);
    });
  });

  document.getElementById("palette-search").addEventListener("input", (e) => {
    const activeTab = document.querySelector(".category-tab.active").dataset.cat;
    renderPalette(activeTab, e.target.value);
  });

  const btnTranslate = document.getElementById("btn-mode-translate");
  const btnRotate = document.getElementById("btn-mode-rotate");
  const btnScale = document.getElementById("btn-mode-scale");

  btnTranslate.addEventListener("click", () => setGizmoMode("translate"));
  btnRotate.addEventListener("click", () => setGizmoMode("rotate"));
  btnScale.addEventListener("click", () => setGizmoMode("scale"));

  const btnSnap = document.getElementById("btn-snap");
  btnSnap.addEventListener("click", () => {
    snapEnabled = !snapEnabled;
    btnSnap.classList.toggle("active", snapEnabled);
    transformControls.setTranslationSnap(snapEnabled ? GRID_SNAP : null);
    transformControls.setRotationSnap(snapEnabled ? ROT_SNAP : null);
  });

  document.getElementById("btn-clear").addEventListener("click", () => {
    if (confirm("Are you sure you want to clear the entire scene?")) {
      clearScene();
    }
  });

  document.getElementById("btn-delete").addEventListener("click", deleteSelected);
  document.getElementById("btn-duplicate").addEventListener("click", duplicateSelected);
  document.getElementById("btn-focus").addEventListener("click", focusSelected);

  const mapInput = document.getElementById("file-input-map");
  document.getElementById("btn-open-map").addEventListener("click", () => mapInput.click());
  mapInput.addEventListener("change", (e) => {
    const file = e.target.files[0];
    if (file) {
      openMapFile(file);
      mapInput.value = "";
    }
  });

  document.getElementById("btn-save-json").addEventListener("click", () => {
    showModal("Save Scene JSON", "Copy this JSON or download it as a backup file:", exportSceneJSON(), "scene.json");
  });

  document.getElementById("btn-export-tscn").addEventListener("click", () => {
    const tscn = generateGodotTscn();
    showModal("Export Godot Scene (.tscn)", "Copy or download this file directly into your Godot project's scenes/ or maps/ directory:", tscn, "custom_level.tscn");
  });

  const modal = document.getElementById("modal-overlay");
  document.getElementById("modal-close").addEventListener("click", () => modal.style.display = "none");
  modal.addEventListener("click", (e) => { if (e.target === modal) modal.style.display = "none"; });

  document.getElementById("modal-copy").addEventListener("click", () => {
    const txt = document.getElementById("modal-textarea");
    txt.select();
    navigator.clipboard.writeText(txt.value);
    alert("Copied to clipboard!");
  });

  document.getElementById("modal-download").addEventListener("click", () => {
    const txt = document.getElementById("modal-textarea").value;
    const filename = modal.dataset.filename || "export.tscn";
    const blob = new Blob([txt], { type: "text/plain;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = filename;
    a.click();
    URL.revokeObjectURL(url);
  });

  document.getElementById("ins-name").addEventListener("input", (e) => {
    if (selectedObject) {
      selectedObject.name = e.target.value;
      updateOutliner();
    }
  });

  ["ins-pos-x", "ins-pos-y", "ins-pos-z"].forEach((id, axisIdx) => {
    document.getElementById(id).addEventListener("input", (e) => {
      if (selectedObject) {
        const val = parseFloat(e.target.value) || 0;
        const axis = ["x", "y", "z"][axisIdx];
        selectedObject.mesh.position[axis] = val;
      }
    });
  });

  document.getElementById("ins-rot-y").addEventListener("input", (e) => {
    if (selectedObject) {
      const deg = parseFloat(e.target.value) || 0;
      selectedObject.mesh.rotation.y = deg * (Math.PI / 180);
    }
  });

  ["ins-scale-x", "ins-scale-y", "ins-scale-z"].forEach((id, axisIdx) => {
    document.getElementById(id).addEventListener("input", (e) => {
      if (selectedObject) {
        const val = parseFloat(e.target.value) || 1;
        const axis = ["x", "y", "z"][axisIdx];
        selectedObject.mesh.scale[axis] = val;
      }
    });
  });
}

function setGizmoMode(mode) {
  transformControls.setMode(mode);
  document.getElementById("btn-mode-translate").classList.toggle("active", mode === "translate");
  document.getElementById("btn-mode-rotate").classList.toggle("active", mode === "rotate");
  document.getElementById("btn-mode-scale").classList.toggle("active", mode === "scale");
}

function deleteSelected() {
  if (!selectedObject) return;
  recordHistory();
  const idx = sceneObjects.findIndex(o => o.id === selectedObject.id);
  if (idx !== -1) {
    scene.remove(selectedObject.mesh);
    if (selectedObject.mesh.geometry) selectedObject.mesh.geometry.dispose();
    if (selectedObject.mesh.material) selectedObject.mesh.material.dispose();
    sceneObjects.splice(idx, 1);
    selectObject(null);
    updateOutliner();
  }
}

function duplicateSelected() {
  if (!selectedObject) return;
  recordHistory();
  const itemDef = catalog.find(c => c.id === selectedObject.asset_id) || {
    id: selectedObject.asset_id,
    name: selectedObject.name,
    category: selectedObject.category,
    type: selectedObject.type,
    kind: selectedObject.kind,
    size: selectedObject.base_size,
    color: "#888888",
    extra: selectedObject.extra
  };

  const newPos = selectedObject.mesh.position.clone().add(new THREE.Vector3(2, 0, 0));
  const newObj = placeItemInScene(itemDef, newPos, selectedObject.mesh.rotation.y, selectedObject.mesh.scale);
  newObj.extra = JSON.parse(JSON.stringify(selectedObject.extra));
  selectObject(newObj);
}

function focusSelected() {
  if (!selectedObject) return;
  const p = selectedObject.mesh.position;
  orbitControls.target.copy(p);
  camera.position.set(p.x + 10, p.y + 10, p.z + 10);
}

function showModal(title, desc, content, filename) {
  const modal = document.getElementById("modal-overlay");
  modal.dataset.filename = filename;
  document.getElementById("modal-title").innerText = title;
  document.getElementById("modal-desc").innerText = desc;
  document.getElementById("modal-textarea").value = content;
  modal.style.display = "flex";
}

function setupEvents() {
  const canvas = document.getElementById("viewport");
  const raycaster = new THREE.Raycaster();
  const mouse = new THREE.Vector2();

  canvas.addEventListener("pointerdown", (e) => {
    if (e.button !== 0) return;
    if (transformControls.dragging) return;

    const rect = canvas.getBoundingClientRect();
    mouse.x = ((e.clientX - rect.left) / rect.width) * 2 - 1;
    mouse.y = -((e.clientY - rect.top) / rect.height) * 2 + 1;

    raycaster.setFromCamera(mouse, camera);
    const meshes = sceneObjects.map(o => o.mesh);
    const intersects = raycaster.intersectObjects(meshes, false);

    if (intersects.length > 0) {
      const hitMesh = intersects[0].object;
      const hitObj = sceneObjects.find(o => o.mesh === hitMesh);
      if (hitObj) {
        selectObject(hitObj);
      }
    }
  });

  window.addEventListener("keydown", (e) => {
    if (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA") return;

    if (e.ctrlKey || e.metaKey) {
      if (e.key === "z" || e.key === "Z") {
        e.preventDefault();
        if (e.shiftKey) {
          redo();
        } else {
          undo();
        }
        return;
      }
      if (e.key === "y" || e.key === "Y") {
        e.preventDefault();
        redo();
        return;
      }
    }

    if (e.key === "w" || e.key === "W") setGizmoMode("translate");
    if (e.key === "e" || e.key === "E") setGizmoMode("rotate");
    if (e.key === "r" || e.key === "R") setGizmoMode("scale");
    if (e.key === "Delete" || e.key === "Backspace") deleteSelected();
    if (e.key === "f" || e.key === "F") focusSelected();
    if ((e.key === "d" || e.key === "D") && e.shiftKey) {
      e.preventDefault();
      duplicateSelected();
    }
  });
}
