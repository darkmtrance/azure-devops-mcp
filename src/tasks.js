// Modelo y reglas de negocio de las tareas.
// Toda la lógica vive en este archivo para que una historia se implemente
// cambiando un solo archivo (el agente lo hará con la herramienta repo_file_write del MCP).

const tasks = [
  { id: 1, title: 'Comprar café', status: 'todo' },
  { id: 2, title: 'Preparar el workshop', status: 'doing' },
];

let nextId = 3;

const VALID_STATUSES = ['todo', 'doing', 'done'];

function listTasks() {
  return tasks;
}

function getTask(id) {
  return tasks.find((t) => t.id === id);
}

function createTask(input) {
  if (!input || typeof input.title !== 'string' || input.title.trim() === '') {
    return { error: 'title is required' };
  }
  const task = { id: nextId++, title: input.title.trim(), status: 'todo' };
  tasks.push(task);
  return { task };
}

function updateStatus(id, status) {
  const task = getTask(id);
  if (!task) return { error: 'task not found', notFound: true };
  if (!VALID_STATUSES.includes(status)) {
    return { error: `status must be one of: ${VALID_STATUSES.join(', ')}` };
  }
  task.status = status;
  return { task };
}

module.exports = { listTasks, getTask, createTask, updateStatus };
