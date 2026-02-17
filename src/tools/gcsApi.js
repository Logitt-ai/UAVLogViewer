const GCS_API_BASE = 'https://storage.googleapis.com/storage/v1'
const DEFAULT_CLIENT_ID =
    '659896067837-89l38kdhdeefnbvk45ieu074vjj9ir89.apps.googleusercontent.com'

// Access token kept in memory (not localStorage) for security
let accessToken = ''

export function getGcsConfig () {
    return {
        bucket: localStorage.getItem('gcsBucket') || 'logitt-aerosentinel',
        clientId: localStorage.getItem('gcsClientId') || DEFAULT_CLIENT_ID
    }
}

export function saveGcsConfig (bucket, clientId) {
    localStorage.setItem('gcsBucket', bucket)
    localStorage.setItem('gcsClientId', clientId)
}

export function setAccessToken (token) {
    accessToken = token
}

export function getAccessToken () {
    return accessToken
}

export function isAuthenticated () {
    return !!accessToken
}

function authHeaders () {
    return { Authorization: `Bearer ${accessToken}` }
}

export async function listBlobs (prefix = '', pageToken = null) {
    const { bucket } = getGcsConfig()
    const params = new URLSearchParams({
        delimiter: '/',
        maxResults: '200'
    })
    if (prefix) params.set('prefix', prefix)
    if (pageToken) params.set('pageToken', pageToken)

    const resp = await fetch(
        `${GCS_API_BASE}/b/${encodeURIComponent(bucket)}/o?${params}`,
        { headers: authHeaders() }
    )
    if (!resp.ok) {
        const body = await resp.text().catch(() => '')
        throw new Error(`GCS error ${resp.status}: ${body}`)
    }
    return resp.json()
}

export async function listAllBlobs (pageToken = null) {
    const { bucket } = getGcsConfig()
    const params = new URLSearchParams({
        maxResults: '500'
    })
    if (pageToken) params.set('pageToken', pageToken)

    const resp = await fetch(
        `${GCS_API_BASE}/b/${encodeURIComponent(bucket)}/o?${params}`,
        { headers: authHeaders() }
    )
    if (!resp.ok) {
        const body = await resp.text().catch(() => '')
        throw new Error(`GCS error ${resp.status}: ${body}`)
    }
    return resp.json()
}

export function getDownloadUrl (objectName) {
    const { bucket } = getGcsConfig()
    const encoded = encodeURIComponent(objectName)
    return `${GCS_API_BASE}/b/${encodeURIComponent(bucket)}/o/${encoded}?alt=media`
}
