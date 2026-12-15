const express = require('express');
const { listTasks, getTask, createTask, updateStatus } = require('./tasks');

const app = express();
app.use(express.json());

app.get('/tasks', (req, res) => res.json(listTasks()));

app.get('/tasks/:id', (req, res) => {
  const task = getTask(Number(req.params.id));
  if (!task) return res.status(404).json({ error: 'task not found' });
  res.json(task);
});

app.post('/tasks', (req, res) => {
  const result = createTask(req.body);
  if (result.error) return res.status(400).json({ error: result.error });
  res.status(201).json(result.task);
});

app.patch('/tasks/:id/status', (req, res) => {
  const result = updateStatus(Number(req.params.id), req.body && req.body.status);
  if (result.notFound) return res.status(404).json({ error: result.error });
  if (result.error) return res.status(400).json({ error: result.error });
  res.json(result.task);
});

const port = process.env.PORT || 3000;
app.listen(port, () => console.log(`task-api escuchando en http://localhost:${port}`));
