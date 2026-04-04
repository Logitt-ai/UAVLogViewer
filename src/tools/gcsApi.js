const GCS_API_BASE = 'https://storage.googleapis.com/storage/v1'
const DEFAULT_CLIENT_ID =
    '659896067837-89l38kdhdeefnbvk45ieu074vjj9ir89.apps.googleusercontent.com'

export const GCS_PRESETS = [
    { label: 'Aerosentinel V2', bucket: 'logitt-aerosentinel', defaultPrefix: 'Uploads/' },
    { label: 'Aerosentinel V3', bucket: 'logitt-aerosentinel-uploads', defaultPrefix: 'uploads/' },
    { label: '51', bucket: 'logitt-51', defaultPrefix: 'Uploads/' },
    { label: 'Kela', bucket: 'logitt-kela', defaultPrefix: 'Uploads/' },
    { label: 'Quadpole', bucket: 'logitt-quad', defaultPrefix: 'Uploads/' }
]

// Access token kept in memory, with localStorage fallback for persistence
let accessToken = ''

export function getGcsConfig () {
    return {
        bucket: localStorage.getItem('gcsBucket') || 'logitt-aerosentinel',
        clientId: localStorage.getItem('gcsClientId') || DEFAULT_CLIENT_ID,
        defaultPrefix: localStorage.getItem('gcsDefaultPrefix') || 'Uploads/'
    }
}

export function saveGcsConfig (bucket, clientId, defaultPrefix) {
    localStorage.setItem('gcsBucket', bucket)
    localStorage.setItem('gcsClientId', clientId)
    if (defaultPrefix != null) {
        localStorage.setItem('gcsDefaultPrefix', defaultPrefix)
    }
}

export function setAccessToken (token) {
    accessToken = token
    if (token) {
        localStorage.setItem('gcsAccessToken', token)
        // Google OAuth tokens last ~1 hour; store expiry as now + 55 minutes
        const expiry = Date.now() + 55 * 60 * 1000
        localStorage.setItem('gcsTokenExpiry', String(expiry))
    } else {
        localStorage.removeItem('gcsAccessToken')
        localStorage.removeItem('gcsTokenExpiry')
    }
}

export function getAccessToken () {
    if (accessToken) return accessToken
    // Fall back to localStorage
    const stored = localStorage.getItem('gcsAccessToken')
    const expiry = localStorage.getItem('gcsTokenExpiry')
    if (stored && expiry && Date.now() < Number(expiry)) {
        accessToken = stored
        return accessToken
    }
    // Expired or missing — clear stale values
    clearStoredToken()
    return ''
}

export function isAuthenticated () {
    return !!getAccessToken()
}

export function clearStoredToken () {
    accessToken = ''
    localStorage.removeItem('gcsAccessToken')
    localStorage.removeItem('gcsTokenExpiry')
}

function authHeaders () {
    return { Authorization: `Bearer ${getAccessToken()}` }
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
