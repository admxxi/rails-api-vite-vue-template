import { createRouter, createWebHistory } from 'vue-router'

export default createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/', name: 'home', component: () => import('../views/home/HomeView.vue') },
    { path: '/auth/callback', name: 'auth-callback', component: () => import('../views/auth/AuthCallbackView.vue') },
  ],
})
