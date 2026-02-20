import { Hono } from "hono";
import { cors } from "hono/cors";
import { db, schema } from "@repo/db";
import { eq } from "drizzle-orm";

const app = new Hono();

app.use("/*", cors());

app.get("/api/todos", async (c) => {
  const todos = await db.select().from(schema.todos).orderBy(schema.todos.createdAt);
  return c.json(todos);
});

app.post("/api/todos", async (c) => {
  const { title } = await c.req.json<{ title: string }>();
  const [todo] = await db.insert(schema.todos).values({ title }).returning();
  return c.json(todo, 201);
});

app.patch("/api/todos/:id", async (c) => {
  const id = Number(c.req.param("id"));
  const [existing] = await db.select().from(schema.todos).where(eq(schema.todos.id, id));
  if (!existing) return c.json({ error: "Not found" }, 404);

  const [todo] = await db
    .update(schema.todos)
    .set({ completed: !existing.completed })
    .where(eq(schema.todos.id, id))
    .returning();
  return c.json(todo);
});

app.delete("/api/todos/:id", async (c) => {
  const id = Number(c.req.param("id"));
  const [deleted] = await db.delete(schema.todos).where(eq(schema.todos.id, id)).returning();
  if (!deleted) return c.json({ error: "Not found" }, 404);
  return c.json(deleted);
});

export default {
  port: 3000,
  fetch: app.fetch,
};
