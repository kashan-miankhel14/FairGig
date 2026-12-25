import { NextRequest } from 'next/server'

const serviceTargets: Record<string, string | undefined> = {
  auth: process.env.AUTH_API_URL || process.env.NEXT_PUBLIC_AUTH_API_URL || 'http://localhost:8001',
  earnings: process.env.EARNINGS_API_URL || process.env.NEXT_PUBLIC_EARNINGS_API_URL || 'http://localhost:8002',
  anomaly: process.env.ANOMALY_API_URL || process.env.NEXT_PUBLIC_ANOMALY_API_URL || 'http://localhost:8003',
  grievance: process.env.GRIEVANCE_API_URL || process.env.NEXT_PUBLIC_GRIEVANCE_API_URL || 'http://localhost:8004',
  analytics: process.env.ANALYTICS_API_URL || process.env.NEXT_PUBLIC_ANALYTICS_API_URL || 'http://localhost:8005',
  certificate: process.env.CERTIFICATE_API_URL || process.env.NEXT_PUBLIC_CERTIFICATE_API_URL || 'http://localhost:8006',
}

type RouteContext = { params: Promise<{ service: string; path: string[] }> }

async function proxyRequest(request: NextRequest, context: RouteContext) {
  const { service, path } = await context.params
  const target = serviceTargets[service]

  if (!target) return Response.json({ error: 'Unknown service' }, { status: 404 })

  const url = new URL(path.join('/'), `${target.replace(/\/$/, '')}/`)
  url.search = request.nextUrl.search

  const headers = new Headers(request.headers)
  headers.delete('host')
  headers.delete('connection')

  const init: RequestInit = {
    method: request.method,
    headers,
    redirect: 'manual',
  }

  if (request.method !== 'GET' && request.method !== 'HEAD') {
    init.body = await request.arrayBuffer()
  }

  try {
    const response = await fetch(url, init)
    const responseHeaders = new Headers(response.headers)
    responseHeaders.delete('content-encoding')
    responseHeaders.delete('content-length')

    return new Response(response.body, {
      status: response.status,
      headers: responseHeaders,
    })
  } catch (error) {
    console.error(`Service proxy failed for ${service}:`, error)
    return Response.json({ error: 'Backend service unavailable' }, { status: 502 })
  }
}

export const GET = proxyRequest
export const POST = proxyRequest
export const PUT = proxyRequest
export const PATCH = proxyRequest
export const DELETE = proxyRequest
