import type { Profile } from "./prompt.ts";

const AREAS = ["skin", "hair", "grooming", "fitness", "style"] as const;
const TIERS = ["Foundation", "Building", "Refining", "Strong"];

const text = (value: unknown, max: number): string =>
  typeof value === "string" ? value.trim().slice(0, max) : "";

const textList = (value: unknown, maxItems: number, maxLength: number): string[] =>
  Array.isArray(value)
    ? value.map((item) => text(item, maxLength)).filter(Boolean).slice(0, maxItems)
    : [];

/** Trims the request to the fields and lengths we expect, or returns null. */
export function parseProfile(body: unknown): Profile | null {
  if (!body || typeof body !== "object") return null;
  const input = body as Record<string, unknown>;
  const age = Number(input.age);
  if (!Number.isInteger(age) || age < 13 || age > 110) return null;
  return {
    firstName: text(input.firstName, 50),
    age,
    height: text(input.height, 20),
    weight: text(input.weight, 20),
    ethnicities: textList(input.ethnicities, 10, 60),
    goals: textList(input.goals, 10, 60),
    inspiration: text(input.inspiration, 40),
    notes: text(input.notes, 500),
  };
}

/** Checks the model's JSON so the app always gets a complete plan, or null. */
export function parsePlan(raw: string) {
  let data: Record<string, unknown>;
  try {
    data = JSON.parse(raw);
  } catch {
    return null;
  }
  if (!data || typeof data !== "object") return null;

  const scores = {} as Record<(typeof AREAS)[number], number>;
  for (const area of AREAS) {
    const score = Number(data[area]);
    if (!Number.isFinite(score)) return null;
    scores[area] = Math.min(10, Math.max(1, score));
  }

  const weeks = Array.isArray(data.weeklyPlan) ? data.weeklyPlan : [];
  const weeklyPlan = weeks.slice(0, 12).map((week, index) => ({
    weekNumber: index + 1,
    title: text(week?.title, 100) || `Week ${index + 1}`,
    focus: text(week?.focus, 200),
    actions: textList(week?.actions, 5, 400),
  }));
  const recommendations = textList(data.recommendations, 7, 400);
  if (weeklyPlan.length !== 12 || weeklyPlan.some((w) => w.actions.length === 0)) return null;
  if (recommendations.length === 0) return null;

  const total = AREAS.reduce((sum, area) => sum + scores[area], 0);
  return {
    ...scores,
    overallScore: Math.round((total / AREAS.length) * 10) / 10,
    tier: TIERS.includes(String(data.tier)) ? String(data.tier) : "Foundation",
    overview: text(data.overview, 800),
    hairAdvice: text(data.hairAdvice, 1200),
    skincareAdvice: text(data.skincareAdvice, 1200),
    ninetyDayGoal: text(data.ninetyDayGoal, 400),
    recommendations,
    weeklyPlan,
  };
}
