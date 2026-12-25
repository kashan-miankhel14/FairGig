'use client'

import React, { createContext, useContext, useEffect, useState } from 'react'
import { authAPI } from '@/lib/api'

interface User {
  id: string
  email: string
  full_name: string
  role: string
  city?: string
  state?: string
  country?: string
  status: string
}

interface AuthContextType {
  user: User | null
  loading: boolean
  login: (email: string, password: string) => Promise<{ error?: string }>
  logout: () => void
}

const AuthContext = createContext<AuthContextType | null>(null)

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<User | null>(null)
  const [loading, setLoading] = useState(true)

  // Load user from localStorage on mount
  useEffect(() => {
    const stored = localStorage.getItem('fairgig_user')
    if (stored) {
      try {
        setUser(JSON.parse(stored))
      } catch {}
    }
    setLoading(false)
  }, [])

  const login = async (email: string, password: string): Promise<{ error?: string }> => {
    try {
      const tokenData = await authAPI.login(email.trim().toLowerCase(), password)
      localStorage.setItem('fairgig_token', tokenData.access_token)
      const data = await authAPI.getUser(tokenData.user_id)

      const userObj: User = {
        id: data.id,
        email: data.email,
        full_name: data.full_name,
        role: data.role,
        city: data.city,
        state: data.state,
        country: data.country,
        status: data.status,
      }
      localStorage.setItem('fairgig_user', JSON.stringify(userObj))
      // Set a simple cookie so middleware can read auth state
      document.cookie = 'fairgig_logged_in=1; path=/; max-age=86400'
      setUser(userObj)
      return {}
    } catch (err: any) {
      return { error: err?.message || 'Login failed. Please try again.' }
    }
  }

  const logout = () => {
    localStorage.removeItem('fairgig_user')
    localStorage.removeItem('fairgig_token')
    // Clear the auth cookie so middleware redirects work
    document.cookie = 'fairgig_logged_in=; path=/; max-age=0'
    setUser(null)
    window.location.href = '/'
  }

  return (
    <AuthContext.Provider value={{ user, loading, login, logout }}>
      {children}
    </AuthContext.Provider>
  )
}

export function useAuth() {
  const ctx = useContext(AuthContext)
  if (!ctx) throw new Error('useAuth must be used within AuthProvider')
  return ctx
}
