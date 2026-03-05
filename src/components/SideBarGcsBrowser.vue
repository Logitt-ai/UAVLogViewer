<template>
    <div class="gcs-browser">
        <!-- Profile selector -->
        <div class="gcs-profile-selector">
            <label class="gcs-label">Bucket Profile</label>
            <select v-model="selectedProfile" class="gcs-select" @change="onProfileChange">
                <option v-for="(preset, i) in presets" :key="i" :value="i">{{ preset.label }}</option>
                <option :value="-1">Custom</option>
            </select>
        </div>

        <!-- Settings toggle -->
        <div class="gcs-settings-toggle" @click="showSettings = !showSettings">
            <i class="fas fa-cog"></i> Settings
            <i :class="showSettings ? 'fas fa-chevron-up' : 'fas fa-chevron-down'" style="float:right"></i>
        </div>

        <!-- Settings panel -->
        <div v-if="showSettings" class="gcs-settings">
            <label class="gcs-label">Bucket</label>
            <input v-model="bucket" class="gcs-input" placeholder="logitt-aerosentinel" />
            <label class="gcs-label">OAuth Client ID</label>
            <input v-model="clientId" class="gcs-input" placeholder="xxxx.apps.googleusercontent.com" />
            <label class="gcs-label">Default Prefix</label>
            <input v-model="defaultPrefix" class="gcs-input" placeholder="uploads/" />
            <button class="gcs-btn" @click="saveSettings">Save</button>
        </div>

        <!-- Not configured -->
        <div v-if="!hasClientId && !showSettings" class="gcs-notice">
            <i class="fas fa-key"></i>
            <p>Configure your OAuth Client ID in Settings to browse bucket files.</p>
        </div>

        <!-- Sign-in button -->
        <div v-if="hasClientId && !authenticated" class="gcs-notice">
            <i class="fas fa-sign-in-alt"></i>
            <p>Sign in with your Google account to access the bucket.</p>
            <button class="gcs-btn gcs-btn-signin" @click="signIn">
                <i class="fab fa-google"></i> Sign in with Google
            </button>
        </div>

        <!-- Browser content (only when authenticated) -->
        <template v-if="authenticated">
            <!-- Path input bar -->
            <div class="gcs-path-bar">
                <span class="gcs-path-prefix-label">{{ defaultPrefix }}</span>
                <input v-model="pathInput" class="gcs-path-input"
                    placeholder="458/2026-01-28/00000001.BIN"
                    @keydown.enter="onPathSubmit"
                    @input="onPathFilter" />
            </div>

            <!-- Search (global) -->
            <div class="gcs-search">
                <input v-model="search" class="gcs-input"
                    placeholder="Search all files in bucket..."
                    @input="onSearchInput" />
            </div>

            <!-- Breadcrumb (hidden during search) -->
            <div v-if="!isSearching" class="gcs-breadcrumb">
                <span class="gcs-crumb" @click="navigateTo(defaultPrefix)">Root</span>
                <template v-for="(seg, i) in breadcrumbs">
                    <span :key="'sep-'+i" class="gcs-sep">/</span>
                    <span :key="'crumb-'+i" class="gcs-crumb" @click="navigateTo(seg.prefix)">{{ seg.name }}</span>
                </template>
            </div>

            <!-- Search mode indicator -->
            <div v-if="isSearching" class="gcs-search-info">
                <i class="fas fa-search"></i> Searching all files
                <span class="gcs-clear-search" @click="clearSearch">&times; Clear</span>
            </div>

            <!-- Loading -->
            <div v-if="loading" class="gcs-loading">
                <i class="fas fa-spinner fa-spin"></i> Loading...
            </div>

            <!-- Error -->
            <div v-else-if="error" class="gcs-error">
                <i class="fas fa-exclamation-triangle"></i> {{ error }}
                <button class="gcs-btn gcs-btn-sm" @click="isSearching ? searchAllFiles() : fetchItems()">Retry</button>
            </div>

            <!-- File list -->
            <ul v-else class="gcs-list">
                <!-- Search results (flat list, full paths) -->
                <template v-if="isSearching">
                    <li v-for="item in searchResults" :key="item.name" class="gcs-item gcs-file"
                        @click="loadFile(item)">
                        <i class="fas fa-file"></i>
                        <span class="gcs-item-name" :title="item.name">{{ item.name }}</span>
                        <span class="gcs-item-meta">{{ formatSize(item.size) }}</span>
                    </li>
                    <li v-if="searchResults.length === 0" class="gcs-empty">
                        No files match "{{ search }}"
                    </li>
                </template>

                <!-- Folder browsing -->
                <template v-else>
                    <li v-for="folder in filteredFolders" :key="folder" class="gcs-item gcs-folder"
                        @click="navigateTo(folder)">
                        <i class="fas fa-folder"></i>
                        <span class="gcs-item-name">{{ folderDisplayName(folder) }}</span>
                    </li>
                    <li v-for="item in filteredFiles" :key="item.name" class="gcs-item gcs-file"
                        @click="loadFile(item)">
                        <i class="fas fa-file"></i>
                        <span class="gcs-item-name">{{ fileDisplayName(item.name) }}</span>
                        <span class="gcs-item-meta">{{ formatSize(item.size) }}</span>
                    </li>
                    <li v-if="filteredFolders.length === 0 && filteredFiles.length === 0" class="gcs-empty">
                        No files found
                    </li>
                </template>
            </ul>

            <!-- Load more (folder mode) -->
            <button v-if="!isSearching && nextPageToken && !loading" class="gcs-btn gcs-btn-block" @click="fetchMore()">
                Load more...
            </button>
            <!-- Load more (search mode) -->
            <button v-if="isSearching && searchPageToken && !loading"
                class="gcs-btn gcs-btn-block" @click="searchLoadMore()">
                Load more results...
            </button>
        </template>
    </div>
</template>

<script>
import {
    getGcsConfig, saveGcsConfig, listBlobs, listAllBlobs, getDownloadUrl,
    setAccessToken, getAccessToken, isAuthenticated, clearStoredToken,
    GCS_PRESETS
} from '../tools/gcsApi'

export default {
    name: 'SideBarGcsBrowser',
    data () {
        const config = getGcsConfig()
        const matchIndex = GCS_PRESETS.findIndex(
            p => p.bucket === config.bucket && p.defaultPrefix === config.defaultPrefix
        )
        return {
            presets: GCS_PRESETS,
            selectedProfile: matchIndex >= 0 ? matchIndex : -1,
            bucket: config.bucket,
            clientId: config.clientId,
            defaultPrefix: config.defaultPrefix,
            authenticated: isAuthenticated(),
            showSettings: false,
            prefix: config.defaultPrefix,
            folders: [],
            files: [],
            nextPageToken: null,
            loading: false,
            error: null,
            search: '',
            pathInput: '',
            tokenClient: null,
            // Search state
            isSearching: false,
            allItems: [],
            searchPageToken: null,
            searchDebounce: null
        }
    },
    computed: {
        hasClientId () {
            return !!this.clientId
        },
        breadcrumbs () {
            if (!this.prefix) return []
            const parts = this.prefix.replace(/\/$/, '').split('/')
            // Skip segments that are part of the default prefix
            const defaultParts = this.defaultPrefix.replace(/\/$/, '').split('/').filter(Boolean)
            const crumbParts = parts.slice(defaultParts.length)
            let base = this.defaultPrefix
            return crumbParts.map((name) => {
                base = base + name + '/'
                return { name, prefix: base }
            })
        },
        filteredFolders () {
            // Only filter on single-segment input (no slash = local filter, slash = path navigation)
            if (!this.pathInput || this.pathInput.includes('/')) return this.folders
            const q = this.pathInput.toLowerCase()
            return this.folders.filter(f => {
                const display = this.folderDisplayName(f).toLowerCase()
                return display.includes(q) || f.toLowerCase().includes(q)
            })
        },
        filteredFiles () {
            if (!this.pathInput || this.pathInput.includes('/')) return this.files
            const q = this.pathInput.toLowerCase()
            return this.files.filter(f => {
                const display = this.fileDisplayName(f.name).toLowerCase()
                return display.includes(q) || f.name.toLowerCase().includes(q)
            })
        },
        searchResults () {
            if (!this.search) return this.allItems
            const q = this.search.toLowerCase()
            return this.allItems.filter(f => f.name.toLowerCase().includes(q))
        }
    },
    mounted () {
        this.initTokenClient()
        if (this.authenticated) {
            this.fetchItems()
        }
    },
    methods: {
        /* eslint-disable camelcase */
        initTokenClient () {
            if (!this.clientId || typeof window.google === 'undefined' || !window.google.accounts) {
                return
            }
            this.tokenClient = window.google.accounts.oauth2.initTokenClient({
                client_id: this.clientId,
                scope: 'https://www.googleapis.com/auth/devstorage.read_only',
                callback: (response) => {
                    if (response.error) {
                        this.error = `Auth error: ${response.error}`
                        return
                    }
                    setAccessToken(response.access_token)
                    this.authenticated = true
                    this.fetchItems()
                }
            })
        },
        /* eslint-enable camelcase */
        signIn () {
            if (!this.tokenClient) {
                this.initTokenClient()
            }
            if (this.tokenClient) {
                this.tokenClient.requestAccessToken()
            } else {
                this.error = 'Google Identity Services not loaded. Check your Client ID and reload.'
            }
        },
        saveSettings () {
            saveGcsConfig(this.bucket, this.clientId, this.defaultPrefix)
            this.showSettings = false
            // Re-detect if the saved config matches a preset
            const matchIndex = GCS_PRESETS.findIndex(
                p => p.bucket === this.bucket && p.defaultPrefix === this.defaultPrefix
            )
            this.selectedProfile = matchIndex >= 0 ? matchIndex : -1
            this.tokenClient = null
            this.authenticated = false
            clearStoredToken()
            this.prefix = this.defaultPrefix
            this.initTokenClient()
        },
        onProfileChange () {
            const idx = this.selectedProfile
            if (idx < 0) return // "Custom" — just keep current values
            const preset = this.presets[idx]
            this.bucket = preset.bucket
            this.defaultPrefix = preset.defaultPrefix
            this.prefix = preset.defaultPrefix
            this.pathInput = ''
            this.search = ''
            this.isSearching = false
            saveGcsConfig(this.bucket, this.clientId, this.defaultPrefix)
            if (this.authenticated) {
                this.fetchItems()
            }
        },

        // --- Path input ---
        onPathSubmit () {
            let raw = this.pathInput.trim()
            if (!raw) return

            // If the input already starts with the default prefix, strip it to avoid double-prepend
            if (raw.startsWith(this.defaultPrefix)) {
                raw = raw.slice(this.defaultPrefix.length)
            }

            const fullPath = this.defaultPrefix + raw
            const isFile = /\.(bin|BIN|tlog|txt|log)$/i.test(raw)

            if (isFile) {
                // Direct file load
                const url = getDownloadUrl(fullPath)
                const token = getAccessToken()
                this.$eventHub.$emit('load-gcs-file', { url, token })
                this.$eventHub.$emit('set-selected', 'home')
            } else {
                // Navigate to folder
                const folderPath = fullPath.endsWith('/') ? fullPath : fullPath + '/'
                this.prefix = folderPath
                this.pathInput = ''
                this.fetchItems()
            }
        },
        onPathFilter () {
            // Live filtering is handled by the filteredFolders/filteredFiles computed props
            // No additional action needed — just reactivity
        },

        // --- Folder browsing ---
        async fetchItems () {
            this.loading = true
            this.error = null
            this.folders = []
            this.files = []
            this.nextPageToken = null
            try {
                const data = await listBlobs(this.prefix)
                this.folders = data.prefixes || []
                this.files = data.items || []
                this.nextPageToken = data.nextPageToken || null
            } catch (e) {
                this.handleError(e)
            } finally {
                this.loading = false
            }
        },
        async fetchMore () {
            if (!this.nextPageToken) return
            this.loading = true
            this.error = null
            try {
                const data = await listBlobs(this.prefix, this.nextPageToken)
                this.folders = this.folders.concat(data.prefixes || [])
                this.files = this.files.concat(data.items || [])
                this.nextPageToken = data.nextPageToken || null
            } catch (e) {
                this.error = e.message
            } finally {
                this.loading = false
            }
        },
        navigateTo (prefix) {
            this.prefix = prefix
            this.search = ''
            this.pathInput = ''
            this.isSearching = false
            this.fetchItems()
        },

        // --- Global search ---
        onSearchInput () {
            clearTimeout(this.searchDebounce)
            if (!this.search.trim()) {
                this.isSearching = false
                return
            }
            this.searchDebounce = setTimeout(() => {
                this.searchAllFiles()
            }, 300)
        },
        async searchAllFiles () {
            this.isSearching = true
            this.loading = true
            this.error = null
            this.allItems = []
            this.searchPageToken = null
            try {
                const data = await listAllBlobs()
                this.allItems = data.items || []
                this.searchPageToken = data.nextPageToken || null
            } catch (e) {
                this.handleError(e)
            } finally {
                this.loading = false
            }
        },
        async searchLoadMore () {
            if (!this.searchPageToken) return
            this.loading = true
            this.error = null
            try {
                const data = await listAllBlobs(this.searchPageToken)
                this.allItems = this.allItems.concat(data.items || [])
                this.searchPageToken = data.nextPageToken || null
            } catch (e) {
                this.error = e.message
            } finally {
                this.loading = false
            }
        },
        clearSearch () {
            this.search = ''
            this.isSearching = false
            this.allItems = []
            this.searchPageToken = null
        },

        // --- Shared ---
        handleError (e) {
            if (e.message.includes('401') || e.message.includes('403')) {
                this.authenticated = false
                clearStoredToken()
                this.error = 'Session expired. Please sign in again.'
            } else {
                this.error = e.message
            }
        },
        loadFile (item) {
            const url = getDownloadUrl(item.name)
            const token = getAccessToken()
            this.$eventHub.$emit('load-gcs-file', { url, token })
            this.$eventHub.$emit('set-selected', 'home')
        },
        folderDisplayName (folder) {
            const parts = folder.replace(/\/$/, '').split('/')
            return parts[parts.length - 1]
        },
        fileDisplayName (name) {
            const parts = name.split('/')
            return parts[parts.length - 1]
        },
        formatSize (bytes) {
            if (!bytes) return ''
            const num = parseInt(bytes, 10)
            if (num < 1024) return num + ' B'
            if (num < 1024 * 1024) return (num / 1024).toFixed(1) + ' KB'
            return (num / (1024 * 1024)).toFixed(1) + ' MB'
        }
    }
}
</script>

<style scoped>
.gcs-browser {
    padding: 8px 12px;
    font-size: 13px;
}

.gcs-profile-selector {
    margin-bottom: 8px;
}

.gcs-select {
    width: 100%;
    padding: 5px 8px;
    background: rgba(47, 60, 83, 0.8);
    border: 1px solid rgba(91, 100, 117, 0.76);
    border-radius: 3px;
    color: #fff;
    font-size: 12px;
    cursor: pointer;
    margin-top: 2px;
}

.gcs-select option {
    background: #2a3448;
    color: #fff;
}

.gcs-settings-toggle {
    cursor: pointer;
    padding: 6px 8px;
    background: rgba(47, 60, 83, 0.63);
    border-radius: 4px;
    margin-bottom: 8px;
}

.gcs-settings-toggle:hover {
    background: rgba(58, 71, 94, 0.63);
}

.gcs-settings {
    padding: 8px;
    background: rgba(0, 0, 0, 0.2);
    border-radius: 4px;
    margin-bottom: 8px;
}

.gcs-label {
    display: block;
    font-size: 11px;
    opacity: 0.7;
    margin-bottom: 2px;
    padding: 0;
}

.gcs-input {
    width: 100%;
    padding: 4px 8px;
    margin-bottom: 6px;
    background: rgba(255, 255, 255, 0.1);
    border: 1px solid rgba(255, 255, 255, 0.2);
    border-radius: 3px;
    color: #fff;
    font-size: 12px;
    box-sizing: border-box;
}

.gcs-input::placeholder {
    color: rgba(255, 255, 255, 0.4);
}

.gcs-btn {
    padding: 4px 12px;
    background: rgba(47, 60, 83, 0.8);
    border: 1px solid rgba(91, 100, 117, 0.76);
    border-radius: 3px;
    color: #fff;
    cursor: pointer;
    font-size: 12px;
}

.gcs-btn:hover {
    background: rgba(58, 71, 94, 0.9);
}

.gcs-btn-sm {
    padding: 2px 8px;
    margin-left: 8px;
    font-size: 11px;
}

.gcs-btn-block {
    display: block;
    width: 100%;
    margin-top: 4px;
}

.gcs-btn-signin {
    margin-top: 10px;
    padding: 8px 16px;
    font-size: 13px;
}

.gcs-btn-signin i {
    margin-right: 6px;
}

.gcs-notice {
    text-align: center;
    padding: 20px 10px;
    opacity: 0.7;
}

.gcs-notice i {
    font-size: 24px;
    display: block;
    margin-bottom: 8px;
}

.gcs-notice p {
    margin: 0;
    font-size: 12px;
}

.gcs-path-bar {
    display: flex;
    align-items: center;
    margin-bottom: 6px;
    background: rgba(0, 0, 0, 0.15);
    border: 1px solid rgba(255, 255, 255, 0.15);
    border-radius: 3px;
    overflow: hidden;
}

.gcs-path-prefix-label {
    padding: 4px 6px;
    font-size: 12px;
    color: rgba(255, 255, 255, 0.4);
    white-space: nowrap;
    flex-shrink: 0;
    background: rgba(255, 255, 255, 0.05);
    border-right: 1px solid rgba(255, 255, 255, 0.1);
}

.gcs-path-input {
    flex: 1;
    padding: 4px 8px;
    background: transparent;
    border: none;
    color: #fff;
    font-size: 12px;
    outline: none;
    min-width: 0;
}

.gcs-path-input::placeholder {
    color: rgba(255, 255, 255, 0.3);
}

.gcs-breadcrumb {
    padding: 4px 0;
    margin-bottom: 6px;
    font-size: 12px;
    overflow-x: auto;
    white-space: nowrap;
}

.gcs-crumb {
    cursor: pointer;
    color: #7aafff;
}

.gcs-crumb:hover {
    text-decoration: underline;
}

.gcs-sep {
    margin: 0 3px;
    opacity: 0.5;
}

.gcs-search {
    margin-bottom: 6px;
}

.gcs-search-info {
    font-size: 11px;
    padding: 4px 0;
    margin-bottom: 6px;
    opacity: 0.7;
}

.gcs-clear-search {
    cursor: pointer;
    color: #7aafff;
    margin-left: 8px;
}

.gcs-clear-search:hover {
    text-decoration: underline;
}

.gcs-loading {
    text-align: center;
    padding: 20px;
    opacity: 0.7;
}

.gcs-error {
    padding: 10px;
    background: rgba(214, 39, 40, 0.2);
    border-radius: 4px;
    color: #ff8a8a;
    font-size: 12px;
}

.gcs-list {
    list-style: none;
    padding: 0;
    margin: 0;
}

.gcs-item {
    display: flex;
    align-items: center;
    padding: 6px 8px;
    cursor: pointer;
    border-radius: 3px;
    border-left: none;
}

.gcs-item:hover {
    background: rgba(52, 70, 100, 0.4);
}

.gcs-item i {
    margin-right: 6px;
    width: 14px;
    text-align: center;
    flex-shrink: 0;
}

.gcs-item-name {
    flex: 1;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.gcs-item-meta {
    font-size: 11px;
    opacity: 0.6;
    margin-left: 8px;
    flex-shrink: 0;
}

.gcs-folder i {
    color: #f0c040;
}

.gcs-file i {
    color: #7aafff;
}

.gcs-empty {
    text-align: center;
    padding: 20px;
    opacity: 0.5;
    list-style: none;
}
</style>
