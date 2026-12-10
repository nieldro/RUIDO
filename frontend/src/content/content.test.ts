import { describe, expect, it } from "vitest";
import { es } from "./es";
import { en } from "./en";
import services from "./services.json";

/** Recorre un objeto y devuelve la ruta de cada hoja («hero.title», «jobs.0.role»…). */
function leaves(value: unknown, path = ""): [string, unknown][] {
  if (value === null || typeof value !== "object") return [[path, value]];
  return Object.entries(value).flatMap(([k, v]) => leaves(v, path ? `${path}.${k}` : k));
}

describe("diccionarios es / en", () => {
  const esLeaves = leaves(es);
  const enLeaves = leaves(en);

  it("tienen exactamente las mismas rutas", () => {
    expect(enLeaves.map(([p]) => p)).toEqual(esLeaves.map(([p]) => p));
  });

  it("no dejan textos vacíos", () => {
    for (const [path, value] of [...esLeaves, ...enLeaves]) {
      if (typeof value === "string") expect(value.trim(), path).not.toBe("");
    }
  });

  it("no dejan marcadores pendientes", () => {
    for (const [path, value] of [...esLeaves, ...enLeaves]) {
      if (typeof value === "string") expect(value, path).not.toMatch(/\[PLACEHOLDER\]|TODO|XXX/);
    }
  });
});

describe("contacto", () => {
  it("el correo es el mismo en español e inglés y tiene forma de correo", () => {
    expect(en.senal.email).toBe(es.senal.email);
    expect(es.senal.email).toMatch(/^[^@\s]+@[^@\s]+\.[^@\s]+$/);
  });
});

describe("historial", () => {
  const periodo = /^\d{2}\/\d{4} – (\d{2}\/\d{4}|hoy|today)$/;

  it("cada periodo tiene el formato mm/aaaa – mm/aaaa o «hoy»", () => {
    for (const job of [...es.historial.jobs, ...en.historial.jobs]) {
      expect(job.period, job.id).toMatch(periodo);
    }
  });

  it("cada empleo tiene los mismos id en ambos idiomas y en el mismo orden", () => {
    expect(en.historial.jobs.map((j) => j.id)).toEqual(es.historial.jobs.map((j) => j.id));
  });
});

describe("otros proyectos", () => {
  it("cada proyecto tiene el mismo id en ambos idiomas y en el mismo orden", () => {
    expect(en.modelo.others.map((p) => p.id)).toEqual(es.modelo.others.map((p) => p.id));
  });

  it("los id no se repiten", () => {
    const ids = es.modelo.others.map((p) => p.id);
    expect(new Set(ids).size).toBe(ids.length);
  });

  it("si hay url, es https", () => {
    for (const p of [...es.modelo.others, ...en.modelo.others]) {
      if (p.url) expect(p.url, p.id).toMatch(/^https:\/\//);
    }
  });
});

describe("herramientas", () => {
  it("no repiten una herramienta dentro de un mismo grupo", () => {
    for (const dict of [es, en]) {
      for (const g of dict.limpieza.groups) expect(new Set(g.tools).size, g.name).toBe(g.tools.length);
    }
  });

  it("ambos idiomas tienen el mismo número de grupos y de herramientas por grupo", () => {
    expect(en.limpieza.groups.map((g) => g.tools.length)).toEqual(es.limpieza.groups.map((g) => g.tools.length));
  });
});

describe("services.json", () => {
  const groupIds = new Set(services.groups.map((g) => g.id));

  it("cada servicio pertenece a un grupo que existe", () => {
    for (const item of services.items) expect(groupIds.has(item.group), item.id).toBe(true);
  });

  it("los id de servicios no se repiten", () => {
    const ids = services.items.map((i) => i.id);
    expect(new Set(ids).size).toBe(ids.length);
  });

  it("el precio es positivo, o null cuando el servicio es a la medida", () => {
    for (const item of services.items) {
      if (item.price !== null) expect(item.price, item.id).toBeGreaterThan(0);
    }
  });

  it("cada servicio tiene nombre en ambos idiomas", () => {
    for (const item of services.items) {
      expect(item.name.es.trim(), item.id).not.toBe("");
      expect(item.name.en.trim(), item.id).not.toBe("");
    }
  });
});
