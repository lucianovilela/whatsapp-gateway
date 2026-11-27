import type { NextRequest } from "next/server";

import { prisma } from "@/app/lib/prisma";
import { isRequestAuthorized } from "@/app/lib/session";

const maxPayloadLength = 64 * 1024;

export async function GET(request: NextRequest) {
  if (!(await isRequestAuthorized(request, { allowSession: true }))) {
    return Response.json({ error: "Não autorizado." }, { status: 401 });
  }

  const q = await prisma.request.findMany({
    where: {
      status: {
        equals: 0,
      },
    },
    select: { id: true, texto: true, dataInclusao: true, status: true },
    orderBy: { id: "asc" },
    take: 100,
  });
  return Response.json(q);
}

export async function POST(request: NextRequest) {
  if (!(await isRequestAuthorized(request))) {
    return Response.json({ error: "Não autorizado." }, { status: 401 });
  }

  const raw = await request.text();

  if (raw.length > maxPayloadLength) {
    return Response.json({ error: "Payload muito grande." }, { status: 413 });
  }

  let res: unknown;
  try {
    res = JSON.parse(raw);
  } catch {
    return Response.json({ error: "JSON inválido." }, { status: 400 });
  }

  if (typeof res !== "object" || res === null) {
    return Response.json({ error: "JSON inválido." }, { status: 400 });
  }

  const req = await prisma.request.create({
    data: {
      texto: JSON.stringify(res),
    },
  });

  return Response.json(req);
}