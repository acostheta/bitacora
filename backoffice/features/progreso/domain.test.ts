import assert from "node:assert/strict";
import { test } from "node:test";

import type { ClanActividad, Etapa, Prueba } from "@/lib/types";
import {
  calcularProgresoClan,
  calcularProgresoEstandar,
  resumenClan,
  resumenEstandar,
  type EvidenciaResumen,
} from "./domain.ts";

function etapa(
  overrides: Partial<Etapa> & Pick<Etapa, "id" | "nombre" | "orden">,
): Etapa {
  return {
    rama: "tropa",
    codigo: overrides.id,
    descripcion: null,
    es_maxima_insignia: false,
    insignia_asset: null,
    created_at: "2026-01-01T00:00:00Z",
    updated_at: "2026-01-01T00:00:00Z",
    ...overrides,
  };
}

function prueba(
  overrides: Partial<Prueba> &
    Pick<Prueba, "id" | "etapa_id" | "grupo" | "nombre" | "tipo" | "orden">,
): Prueba {
  return {
    descripcion: overrides.nombre,
    grupo_orden: 1,
    grupo_minimo: 0,
    created_at: "2026-01-01T00:00:00Z",
    updated_at: "2026-01-01T00:00:00Z",
    ...overrides,
  };
}

function evidencia(
  overrides: Partial<EvidenciaResumen> & Pick<EvidenciaResumen, "id">,
): EvidenciaResumen {
  return {
    prueba_id: null,
    clan_etapa_id: null,
    clan_actividad_id: null,
    clan_personal_id: null,
    media_tipo: "foto",
    ...overrides,
  };
}

function actividad(
  overrides: Partial<ClanActividad> &
    Pick<ClanActividad, "id" | "nombre" | "tipo" | "orden">,
): ClanActividad {
  return {
    area: "Área",
    area_orden: 1,
    subarea: "Subárea",
    subarea_orden: 1,
    descripcion: overrides.nombre,
    ...overrides,
  };
}

test("progreso estándar suma básicas y opcionales requeridas por grupo", () => {
  const etapas = [
    etapa({ id: "e1", nombre: "Aventurero", orden: 1 }),
    etapa({ id: "e2", nombre: "Explorador", orden: 2 }),
  ];

  const pruebas = [
    prueba({ id: "a1", etapa_id: "e1", grupo: "Grupo A", grupo_orden: 1, nombre: "A1", tipo: "basico", orden: 1, grupo_minimo: 1 }),
    prueba({ id: "a2", etapa_id: "e1", grupo: "Grupo A", grupo_orden: 1, nombre: "A2", tipo: "basico", orden: 2, grupo_minimo: 1 }),
    prueba({ id: "a3", etapa_id: "e1", grupo: "Grupo A", grupo_orden: 1, nombre: "A3", tipo: "opcional", orden: 3, grupo_minimo: 1 }),
    prueba({ id: "b1", etapa_id: "e1", grupo: "Grupo B", grupo_orden: 2, nombre: "B1", tipo: "basico", orden: 4, grupo_minimo: 0 }),
    prueba({ id: "c1", etapa_id: "e2", grupo: "Grupo C", grupo_orden: 1, nombre: "C1", tipo: "basico", orden: 1, grupo_minimo: 0 }),
  ];

  const evidencias = ["a1", "a3", "b1", "c1"].map((pruebaId, index) =>
    evidencia({ id: `ev-${index}`, prueba_id: pruebaId }),
  );

  const progreso = calcularProgresoEstandar(etapas, pruebas, evidencias);

  assert.equal(progreso.length, 2);
  assert.equal(progreso[0].totalBasicos, 3);
  assert.equal(progreso[0].basicosCompletados, 2);
  assert.equal(progreso[0].totalRequeridos, 4);
  assert.equal(progreso[0].completadosRequeridos, 3);
  assert.equal(progreso[0].gruposCompletos, 1);
  assert.equal(progreso[0].completa, false);
  assert.equal(progreso[0].porcentaje, 0.75);

  assert.equal(progreso[1].completa, true);

  const resumen = resumenEstandar(progreso, evidencias);
  assert.equal(resumen.etapasCompletas, 1);
  assert.equal(resumen.etapaActual?.id, "e1");
  assert.equal(resumen.totalRequeridos, 5);
  assert.equal(resumen.completadosRequeridos, 4);
  assert.equal(resumen.porcentaje, 0.8);
});

test("las opcionales completadas se topan al mínimo del grupo", () => {
  const etapas = [etapa({ id: "e1", nombre: "Etapa", orden: 1 })];
  const pruebas = [
    prueba({ id: "b1", etapa_id: "e1", grupo: "G", grupo_orden: 1, nombre: "B1", tipo: "basico", orden: 1, grupo_minimo: 2 }),
    prueba({ id: "o1", etapa_id: "e1", grupo: "G", grupo_orden: 1, nombre: "O1", tipo: "opcional", orden: 2, grupo_minimo: 2 }),
    prueba({ id: "o2", etapa_id: "e1", grupo: "G", grupo_orden: 1, nombre: "O2", tipo: "opcional", orden: 3, grupo_minimo: 2 }),
    prueba({ id: "o3", etapa_id: "e1", grupo: "G", grupo_orden: 1, nombre: "O3", tipo: "opcional", orden: 4, grupo_minimo: 2 }),
  ];
  const evidencias = ["b1", "o1", "o2", "o3"].map((pruebaId, index) =>
    evidencia({ id: `ev-${index}`, prueba_id: pruebaId }),
  );

  const [resultado] = calcularProgresoEstandar(etapas, pruebas, evidencias);

  assert.equal(resultado.etapa.id, "e1");
  assert.equal(resultado.completadosRequeridos, 3);
  assert.equal(resultado.totalRequeridos, 3);
  assert.equal(resultado.porcentaje, 1);
  assert.equal(resultado.completa, true);
});

test("progreso de Clan cuenta cada actividad una vez y aplica cuotas B/O/P", () => {
  const etapas = [
    etapa({
      id: "c1",
      rama: "clan",
      nombre: "Precursor",
      orden: 1,
      basicos_requeridos: 2,
      opcionales_requeridos: 2,
      personales_requeridos: 1,
    }),
  ];

  const actividades = [
    actividad({ id: "act-b1", nombre: "B1", tipo: "basico", orden: 1 }),
    actividad({ id: "act-b2", nombre: "B2", tipo: "basico", orden: 2 }),
    actividad({ id: "act-o1", nombre: "O1", tipo: "opcional", orden: 3 }),
    actividad({ id: "act-o2", nombre: "O2", tipo: "opcional", orden: 4 }),
  ];

  const personales = [{ id: "p1", etapa_id: "c1", nombre: "Personal 1" }];

  const evidencias = [
    evidencia({ id: "e1", clan_etapa_id: "c1", clan_actividad_id: "act-b1" }),
    evidencia({ id: "e2", clan_etapa_id: "c1", clan_actividad_id: "act-b1" }),
    evidencia({ id: "e3", clan_etapa_id: "c1", clan_actividad_id: "act-b2" }),
    evidencia({ id: "e4", clan_etapa_id: "c1", clan_actividad_id: "act-o1" }),
    evidencia({ id: "e5", clan_etapa_id: "c1", clan_personal_id: "p1" }),
  ];

  const [resultado] = calcularProgresoClan(
    etapas,
    actividades,
    personales,
    evidencias,
  );

  assert.equal(resultado.basicosCompletados, 2);
  assert.equal(resultado.opcionalesCompletados, 1);
  assert.equal(resultado.personalesCompletados, 1);
  assert.equal(resultado.actividadesCompletadas.length, 3);
  assert.equal(resultado.totalRequeridos, 5);
  assert.equal(resultado.completadosRequeridos, 4);
  assert.equal(resultado.completa, false);

  const resumen = resumenClan([resultado], evidencias);
  assert.equal(resumen.etapaActual?.id, "c1");
  assert.equal(resumen.porcentaje, 0.8);
});

test("progreso de Clan capa las cuotas y marca la etapa completa", () => {
  const etapas = [
    etapa({
      id: "c1",
      rama: "clan",
      nombre: "Precursor",
      orden: 1,
      basicos_requeridos: 2,
      opcionales_requeridos: 2,
      personales_requeridos: 0,
    }),
  ];
  const actividades = [
    actividad({ id: "b1", nombre: "B1", tipo: "basico", orden: 1 }),
    actividad({ id: "b2", nombre: "B2", tipo: "basico", orden: 2 }),
    actividad({ id: "o1", nombre: "O1", tipo: "opcional", orden: 3 }),
    actividad({ id: "o2", nombre: "O2", tipo: "opcional", orden: 4 }),
    actividad({ id: "o3", nombre: "O3", tipo: "opcional", orden: 5 }),
  ];
  const evidencias = ["b1", "b2", "o1", "o2", "o3"].map((id, index) =>
    evidencia({
      id: `ev-${index}`,
      clan_etapa_id: "c1",
      clan_actividad_id: id,
    }),
  );

  const [resultado] = calcularProgresoClan(etapas, actividades, [], evidencias);

  assert.equal(resultado.opcionalesCompletados, 3);
  assert.equal(resultado.completadosRequeridos, 4);
  assert.equal(resultado.totalRequeridos, 4);
  assert.equal(resultado.porcentaje, 1);
  assert.equal(resultado.completa, true);
});
