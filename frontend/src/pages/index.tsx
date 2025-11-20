import { useState, useEffect } from 'react';
import Head from 'next/head';
import Link from 'next/link';
import { ConnectButton } from '@rainbow-me/rainbowkit';
import { useAccount } from 'wagmi';
import {
  Tractor,
  Users,
  Vote,
  DollarSign,
  TrendingUp,
  Calendar,
  Activity,
} from 'lucide-react';

export default function Home() {
  const { address, isConnected } = useAccount();
  const [stats, setStats] = useState({
    totalAssets: 0,
    activeMembers: 0,
    totalUsageHours: 0,
    availableAssets: 0,
  });

  useEffect(() => {
    // Fetch stats from backend
    // This is a placeholder - implement actual API calls
    setStats({
      totalAssets: 5,
      activeMembers: 23,
      totalUsageHours: 456,
      availableAssets: 3,
    });
  }, []);

  return (
    <>
      <Head>
        <title>TractorShare DAO - Decentralized Agricultural Cooperative</title>
        <meta
          name="description"
          content="Share agricultural equipment through blockchain-powered cooperative ownership"
        />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <link rel="icon" href="/favicon.ico" />
        <link rel="manifest" href="/manifest.json" />
        <meta name="theme-color" content="#22c55e" />
      </Head>

      <div className="min-h-screen bg-gradient-to-br from-green-50 to-blue-50 dark:from-gray-900 dark:to-gray-800">
        {/* Header */}
        <header className="border-b border-gray-200 dark:border-gray-700 bg-white/80 dark:bg-gray-900/80 backdrop-blur-sm sticky top-0 z-50">
          <div className="container mx-auto px-4 py-4">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-2">
                <Tractor className="w-8 h-8 text-primary-600" />
                <h1 className="text-2xl font-bold text-gray-900 dark:text-white">
                  TractorShare DAO
                </h1>
              </div>
              <ConnectButton />
            </div>
          </div>
        </header>

        {/* Main Content */}
        <main className="container mx-auto px-4 py-8">
          {!isConnected ? (
            /* Welcome Section */
            <div className="text-center py-20">
              <Tractor className="w-24 h-24 mx-auto text-primary-600 mb-6 animate-pulse-slow" />
              <h2 className="text-4xl font-bold mb-4 text-gray-900 dark:text-white">
                Welcome to TractorShare DAO
              </h2>
              <p className="text-xl text-gray-600 dark:text-gray-300 mb-8 max-w-2xl mx-auto">
                A decentralized cooperative for sharing agricultural equipment.
                Built on blockchain for transparency, fairness, and efficiency.
              </p>
              <ConnectButton />

              {/* Features */}
              <div className="grid md:grid-cols-3 gap-6 mt-16 max-w-5xl mx-auto">
                <div className="card">
                  <Users className="w-12 h-12 text-primary-600 mx-auto mb-4" />
                  <h3 className="text-xl font-semibold mb-2">Cooperative Ownership</h3>
                  <p className="text-gray-600 dark:text-gray-300">
                    Pool resources to purchase expensive machinery collectively
                  </p>
                </div>

                <div className="card">
                  <Activity className="w-12 h-12 text-primary-600 mx-auto mb-4" />
                  <h3 className="text-xl font-semibold mb-2">NFC Tracking</h3>
                  <p className="text-gray-600 dark:text-gray-300">
                    Verifiable usage tracking via NFC technology and blockchain
                  </p>
                </div>

                <div className="card">
                  <Vote className="w-12 h-12 text-primary-600 mx-auto mb-4" />
                  <h3 className="text-xl font-semibold mb-2">Democratic Governance</h3>
                  <p className="text-gray-600 dark:text-gray-300">
                    Vote on important decisions using your ownership shares
                  </p>
                </div>
              </div>
            </div>
          ) : (
            /* Dashboard */
            <>
              <div className="mb-8">
                <h2 className="text-3xl font-bold mb-2 text-gray-900 dark:text-white">
                  Dashboard
                </h2>
                <p className="text-gray-600 dark:text-gray-300">
                  Welcome back, {address?.slice(0, 6)}...{address?.slice(-4)}
                </p>
              </div>

              {/* Stats Grid */}
              <div className="grid md:grid-cols-4 gap-6 mb-8">
                <div className="card">
                  <div className="flex items-center justify-between mb-2">
                    <span className="text-gray-600 dark:text-gray-300">Total Assets</span>
                    <Tractor className="w-5 h-5 text-primary-600" />
                  </div>
                  <p className="text-3xl font-bold text-gray-900 dark:text-white">
                    {stats.totalAssets}
                  </p>
                </div>

                <div className="card">
                  <div className="flex items-center justify-between mb-2">
                    <span className="text-gray-600 dark:text-gray-300">Active Members</span>
                    <Users className="w-5 h-5 text-primary-600" />
                  </div>
                  <p className="text-3xl font-bold text-gray-900 dark:text-white">
                    {stats.activeMembers}
                  </p>
                </div>

                <div className="card">
                  <div className="flex items-center justify-between mb-2">
                    <span className="text-gray-600 dark:text-gray-300">Usage Hours</span>
                    <TrendingUp className="w-5 h-5 text-primary-600" />
                  </div>
                  <p className="text-3xl font-bold text-gray-900 dark:text-white">
                    {stats.totalUsageHours}
                  </p>
                </div>

                <div className="card">
                  <div className="flex items-center justify-between mb-2">
                    <span className="text-gray-600 dark:text-gray-300">Available Now</span>
                    <Activity className="w-5 h-5 text-primary-600" />
                  </div>
                  <p className="text-3xl font-bold text-gray-900 dark:text-white">
                    {stats.availableAssets}
                  </p>
                </div>
              </div>

              {/* Quick Actions */}
              <div className="grid md:grid-cols-3 gap-6">
                <Link href="/assets" className="card hover:shadow-lg transition-shadow cursor-pointer">
                  <Tractor className="w-12 h-12 text-primary-600 mb-4" />
                  <h3 className="text-xl font-semibold mb-2">Browse Assets</h3>
                  <p className="text-gray-600 dark:text-gray-300">
                    View and book available equipment
                  </p>
                </Link>

                <Link href="/booking" className="card hover:shadow-lg transition-shadow cursor-pointer">
                  <Calendar className="w-12 h-12 text-primary-600 mb-4" />
                  <h3 className="text-xl font-semibold mb-2">My Bookings</h3>
                  <p className="text-gray-600 dark:text-gray-300">
                    Manage your reservations and usage
                  </p>
                </Link>

                <Link href="/governance" className="card hover:shadow-lg transition-shadow cursor-pointer">
                  <Vote className="w-12 h-12 text-primary-600 mb-4" />
                  <h3 className="text-xl font-semibold mb-2">Governance</h3>
                  <p className="text-gray-600 dark:text-gray-300">
                    Vote on proposals and decisions
                  </p>
                </Link>
              </div>
            </>
          )}
        </main>

        {/* Footer */}
        <footer className="border-t border-gray-200 dark:border-gray-700 mt-20 py-8">
          <div className="container mx-auto px-4 text-center text-gray-600 dark:text-gray-400">
            <p className="mb-2">
              TractorShare DAO - NGI TRUSTCHAIN Hackathon Project
            </p>
            <p className="text-sm">
              Powered by Blockchain | Multi-Domain Asset Sharing | X402 Payments
            </p>
          </div>
        </footer>
      </div>
    </>
  );
}
