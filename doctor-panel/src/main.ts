import { createApp } from 'vue'
import { router } from './router'
import App from './App.vue'
import './assets/globals.css'
import './assets/dashboard-glass.css'
import './assets/glass-bento.css'
import './assets/dashboard-layout.css'
import './assets/auth-glass.css'

createApp(App).use(router).mount('#app')
