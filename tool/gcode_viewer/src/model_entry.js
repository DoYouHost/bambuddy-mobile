/*
 * The model preview behind "rotate and move objects" (server #3971).
 *
 * Runs in the WebView like the G-code preview (see entry.js). The controls are
 * Flutter's; this page draws the model, lets a finger orbit it and drag the
 * selected object, and says what was tapped or dragged. Its state is whatever
 * the app last sent through `window.bbApply`.
 *
 * The parsing and the pivots are the server frontend's own (vendor/), so what
 * is drawn turns about the same point the server turns it about.
 */
import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { TransformControls } from 'three/examples/jsm/controls/TransformControls.js';
import { STLLoader } from 'three/examples/jsm/loaders/STLLoader.js';

import {
  parse3MF,
  buildEditableModelGroup,
  prepareEditableInstances,
  applyManualTransforms,
  rotationInstanceBounds,
  printableModelBounds,
} from './vendor/modelScene.ts';
import {
  anglesFromViewerQuaternion,
  ZERO_POSITION,
  ZERO_ROTATION,
} from './vendor/objectRotation.ts';

const cfg = window.__BB || {};

function post(message) {
  try {
    window.BambuddyModel.postMessage(JSON.stringify(message));
  } catch (e) {
    /* channel missing (a browser, a test) */
  }
}

document.documentElement.classList.toggle('light', !cfg.dark);
const view = document.getElementById('view');

let state = {
  plate: null,
  selected: null,
  mode: 'rotate',
  rotations: {},
  positions: {},
  lockRotate: false,
  lockMove: false,
  ...cfg.state,
};

let renderer;
try {
  renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
} catch (e) {
  post({ type: 'error', reason: 'script' });
  throw e;
}
// A 3x phone screen quadruples the fragment load for no visible gain here.
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
view.appendChild(renderer.domElement);

const scene = new THREE.Scene();
scene.add(new THREE.HemisphereLight(0xffffff, 0x444444, 2.2));
const key = new THREE.DirectionalLight(0xffffff, 1.4);
key.position.set(1, 3, 2);
scene.add(key);

const camera = new THREE.PerspectiveCamera(40, 1, 1, 20000);
const orbit = new OrbitControls(camera, renderer.domElement);
const gizmo = new TransformControls(camera, renderer.domElement);
gizmo.setSpace('world');
gizmo.setRotationSnap(THREE.MathUtils.degToRad(1));
gizmo.setTranslationSnap(1);
// Bigger than the desktop default: these are dragged with a finger.
gizmo.setSize(1.4);
scene.add(gizmo.getHelper());

const render = () => renderer.render(scene, camera);

function resize() {
  const width = view.clientWidth || 1;
  const height = view.clientHeight || 1;
  renderer.setSize(width, height, false);
  camera.aspect = width / height;
  camera.updateProjectionMatrix();
  render();
}
new ResizeObserver(resize).observe(view);
orbit.addEventListener('change', render);
gizmo.addEventListener('change', render);

let parsed = null;
let stl = null;
let group = null;
let grid = null;
let builtPlate = null;
let dragging = false;

const instances = () => (group ? group.children : []);
const instanceAt = (index) =>
  instances().find((i) => i.userData.instanceIndex === index);

/** The plate's objects, rebuilt only when the plate changes. */
function build() {
  if (group) {
    gizmo.detach();
    scene.remove(group);
    group.traverse((c) => {
      if (c.isMesh) {
        c.geometry.dispose();
        c.material.dispose();
      }
    });
  }
  if (parsed) {
    group = buildEditableModelGroup(parsed, state.plate, cfg.colors);
  } else {
    group = new THREE.Group();
    const instance = new THREE.Group();
    instance.userData.instanceIndex = 0;
    instance.add(
      new THREE.Mesh(
        stl.clone(),
        new THREE.MeshStandardMaterial({
          color: new THREE.Color(cfg.colors?.[0] || '#00ae42'),
          roughness: 0.62,
        }),
      ),
    );
    group.add(instance);
  }
  builtPlate = state.plate;
  prepareEditableInstances(group);
  scene.add(group);
  frame();
}

/** Looks at the whole plate from the slicer's three-quarter angle. */
function frame() {
  const box = printableModelBounds(group);
  if (box.isEmpty()) return;
  const centre = box.getCenter(new THREE.Vector3());
  const radius = Math.max(box.getSize(new THREE.Vector3()).length() / 2, 40);
  const vertical = THREE.MathUtils.degToRad(camera.fov);
  const horizontal = 2 * Math.atan(Math.tan(vertical / 2) * camera.aspect);
  const distance =
    (1.15 * radius) / Math.sin(Math.min(vertical, horizontal) / 2);
  camera.position
    .set(0.45, 0.65, 1)
    .normalize()
    .multiplyScalar(distance)
    .add(centre);
  orbit.target.copy(centre);
  orbit.update();

  if (grid) {
    scene.remove(grid);
    grid.geometry.dispose();
    grid.material.dispose();
  }
  const size = Math.max(256, Math.ceil(radius * 2));
  grid = new THREE.GridHelper(size, Math.ceil(size / 16), 0x777777, 0x555555);
  grid.position.set(centre.x, box.min.y, centre.z);
  scene.add(grid);
}

/** Turns and moves every object as the app says, and puts the handles on one. */
function place() {
  for (const instance of instances()) {
    const index = instance.userData.instanceIndex;
    applyManualTransforms(
      instance,
      (!state.lockRotate && state.rotations[index]) || ZERO_ROTATION,
      (!state.lockMove && state.positions[index]) || ZERO_POSITION,
    );
    const selected = index === state.selected;
    instance.traverse((c) => {
      if (c.isMesh) c.material.emissive.setHex(selected ? 0x333333 : 0);
    });
  }
  const selected = instanceAt(state.selected);
  const moving = state.mode === 'move';
  if (selected && !(moving ? state.lockMove : state.lockRotate)) {
    gizmo.setMode(moving ? 'translate' : 'rotate');
    // Never printer Z: the viewport's up axis stays out of a move.
    gizmo.showY = !moving;
    gizmo.attach(selected);
  } else {
    gizmo.detach();
  }
  render();
}

/** Keeps the object's lowest point where the file had it. */
function seat(instance) {
  const bounds = rotationInstanceBounds(instance);
  instance.position.y += instance.userData.originalMinY - bounds.min.y;
}
gizmo.addEventListener('objectChange', () => {
  if (gizmo.object) seat(gizmo.object);
});

/** What a drag did to the attached object, kept on the bed and sent home. */
function dragged() {
  const instance = gizmo.object;
  if (!instance) return;
  const index = instance.userData.instanceIndex;
  seat(instance);
  // What the handles were doing, not what the app asks for by now.
  if (gizmo.getMode() === 'translate') {
    const pivot = instance.userData.rotationPivot;
    const position = {
      x: Math.round((instance.position.x - pivot.x) * 1000) / 1000,
      y: Math.round((pivot.z - instance.position.z) * 1000) / 1000,
    };
    state.positions = { ...state.positions, [index]: position };
    post({ type: 'move', index, ...position });
  } else {
    const rotation = anglesFromViewerQuaternion(instance.quaternion);
    state.rotations = { ...state.rotations, [index]: rotation };
    post({ type: 'rotate', index, ...rotation });
  }
  render();
}

gizmo.addEventListener('dragging-changed', (event) => {
  dragging = Boolean(event.value);
  orbit.enabled = !dragging;
  // Sent once, when the finger lifts.
  if (dragging) return;
  dragged();
  if (state.plate !== builtPlate) build();
  place();
});

// A tap selects; a swipe orbits.
let down = null;
renderer.domElement.addEventListener('pointerdown', (e) => {
  down = gizmo.axis || dragging ? null : { x: e.clientX, y: e.clientY };
});
renderer.domElement.addEventListener('pointerup', (e) => {
  if (!down || !group) return;
  const moved = Math.hypot(e.clientX - down.x, e.clientY - down.y);
  down = null;
  if (moved > 8) return;
  const rect = renderer.domElement.getBoundingClientRect();
  const pointer = new THREE.Vector2(
    ((e.clientX - rect.left) / rect.width) * 2 - 1,
    -((e.clientY - rect.top) / rect.height) * 2 + 1,
  );
  const ray = new THREE.Raycaster();
  ray.setFromCamera(pointer, camera);
  let hit = ray.intersectObject(group, true)[0]?.object;
  while (hit && hit.userData.instanceIndex === undefined) hit = hit.parent;
  if (hit) post({ type: 'select', index: hit.userData.instanceIndex });
});

window.bbApply = (next) => {
  state = { ...state, ...next };
  if (!group || dragging) return;
  if (state.plate !== builtPlate) build();
  place();
};

async function load() {
  post({ type: 'loading' });
  let response;
  try {
    response = await fetch(cfg.url, { headers: cfg.headers || {} });
  } catch (e) {
    return post({ type: 'error', reason: 'network' });
  }
  if (!response.ok) {
    return post({ type: 'error', reason: 'http', status: response.status });
  }
  try {
    const bytes = await response.arrayBuffer();
    let objects;
    if (cfg.fileType === 'stl') {
      stl = new STLLoader().parse(bytes);
      // Printer Z is up in the file, Y is up here.
      stl.rotateX(-Math.PI / 2);
      // Many files write zero normals, which would draw black.
      stl.computeVertexNormals();
      objects = [{ index: 0, name: null, plate: null }];
    } else {
      parsed = await parse3MF(bytes);
      if (!parsed.objects.size) return post({ type: 'error', reason: 'empty' });
      objects = parsed.buildItems.map((item) => ({
        index: item.instanceIndex,
        name: item.name,
        plate: item.plateId ?? null,
      }));
    }
    if (!objects.length) return post({ type: 'error', reason: 'empty' });
    build();
    place();
    post({ type: 'objects', objects });
  } catch (e) {
    post({ type: 'error', reason: 'script' });
  }
}

window.addEventListener('error', () => post({ type: 'error', reason: 'script' }));
load();
