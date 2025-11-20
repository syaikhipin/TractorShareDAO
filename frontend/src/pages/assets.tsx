import { useState, useEffect } from 'react';
import Head from 'next/head';
import Link from 'next/link';
import { ConnectButton } from '@rainbow-me/rainbowkit';
import { useAccount } from 'wagmi';
import { Tractor, ArrowLeft, Clock, DollarSign, CheckCircle } from 'lucide-react';
import toast from 'react-hot-toast';

interface Asset {
  id: string;
  name: string;
  category: string;
  status: number;
  hourlyRate: string;
  totalUsageHours: string;
}

export default function Assets() {
  const { address, isConnected } = useAccount();
  const [assets, setAssets] = useState<Asset[]>([]);
  const [loading, setLoading] = useState(true);
  const [filter, setFilter] = useState('all');

  useEffect(() => {
    if (isConnected) {
      fetchAssets();
    }
  }, [isConnected]);

  const fetchAssets = async () => {
    try {
      setLoading(true);
      // Placeholder - implement actual API call
      const mockAssets: Asset[] = [
        {
          id: '0',
          name: 'John Deere S790 Combine Harvester',
          category: 'Agriculture',
          status: 0,
          hourlyRate: '100',
          totalUsageHours: '245',
        },
        {
          id: '1',
          name: 'Case IH Magnum 340 Tractor',
          category: 'Agriculture',
          status: 1,
          hourlyRate: '75',
          totalUsageHours: '189',
        },
        {
          id: '2',
          name: 'New Holland CR10.90 Harvester',
          category: 'Agriculture',
          status: 0,
          hourlyRate: '95',
          totalUsageHours: '156',
        },
      ];

      setTimeout(() => {
        setAssets(mockAssets);
        setLoading(false);
      }, 500);
    } catch (error) {
      console.error('Failed to fetch assets:', error);
      toast.error('Failed to load assets');
      setLoading(false);
    }
  };

  const getStatusLabel = (status: number) => {
    switch (status) {
      case 0:
        return { label: 'Available', color: 'text-green-600 bg-green-100' };
      case 1:
        return { label: 'In Use', color: 'text-yellow-600 bg-yellow-100' };
      case 2:
        return { label: 'Maintenance', color: 'text-red-600 bg-red-100' };
      case 3:
        return { label: 'Retired', color: 'text-gray-600 bg-gray-100' };
      default:
        return { label: 'Unknown', color: 'text-gray-600 bg-gray-100' };
    }
  };

  return (
    <>
      <Head>
        <title>Assets - TractorShare DAO</title>
      </Head>

      <div className="min-h-screen bg-gradient-to-br from-green-50 to-blue-50 dark:from-gray-900 dark:to-gray-800">
        <header className="border-b border-gray-200 dark:border-gray-700 bg-white/80 dark:bg-gray-900/80 backdrop-blur-sm">
          <div className="container mx-auto px-4 py-4">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-4">
                <Link href="/" className="text-gray-600 hover:text-gray-900 dark:text-gray-400 dark:hover:text-white">
                  <ArrowLeft className="w-6 h-6" />
                </Link>
                <div className="flex items-center gap-2">
                  <Tractor className="w-8 h-8 text-primary-600" />
                  <h1 className="text-2xl font-bold text-gray-900 dark:text-white">
                    Assets
                  </h1>
                </div>
              </div>
              <ConnectButton />
            </div>
          </div>
        </header>

        <main className="container mx-auto px-4 py-8">
          {!isConnected ? (
            <div className="text-center py-20">
              <p className="text-xl text-gray-600 dark:text-gray-300 mb-4">
                Please connect your wallet to view assets
              </p>
              <ConnectButton />
            </div>
          ) : (
            <>
              {/* Filter */}
              <div className="mb-6 flex gap-2">
                <button
                  onClick={() => setFilter('all')}
                  className={`px-4 py-2 rounded-lg font-medium transition-colors ${
                    filter === 'all'
                      ? 'bg-primary-600 text-white'
                      : 'bg-white dark:bg-gray-800 text-gray-700 dark:text-gray-300'
                  }`}
                >
                  All Assets
                </button>
                <button
                  onClick={() => setFilter('available')}
                  className={`px-4 py-2 rounded-lg font-medium transition-colors ${
                    filter === 'available'
                      ? 'bg-primary-600 text-white'
                      : 'bg-white dark:bg-gray-800 text-gray-700 dark:text-gray-300'
                  }`}
                >
                  Available
                </button>
                <button
                  onClick={() => setFilter('inuse')}
                  className={`px-4 py-2 rounded-lg font-medium transition-colors ${
                    filter === 'inuse'
                      ? 'bg-primary-600 text-white'
                      : 'bg-white dark:bg-gray-800 text-gray-700 dark:text-gray-300'
                  }`}
                >
                  In Use
                </button>
              </div>

              {/* Assets Grid */}
              {loading ? (
                <div className="text-center py-20">
                  <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-primary-600 mx-auto"></div>
                  <p className="mt-4 text-gray-600 dark:text-gray-300">Loading assets...</p>
                </div>
              ) : (
                <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-6">
                  {assets
                    .filter((asset) => {
                      if (filter === 'all') return true;
                      if (filter === 'available') return asset.status === 0;
                      if (filter === 'inuse') return asset.status === 1;
                      return true;
                    })
                    .map((asset) => {
                      const status = getStatusLabel(asset.status);
                      return (
                        <div key={asset.id} className="card hover:shadow-xl transition-shadow">
                          <div className="flex items-start justify-between mb-4">
                            <Tractor className="w-12 h-12 text-primary-600" />
                            <span className={`px-3 py-1 rounded-full text-sm font-medium ${status.color}`}>
                              {status.label}
                            </span>
                          </div>

                          <h3 className="text-xl font-semibold mb-2 text-gray-900 dark:text-white">
                            {asset.name}
                          </h3>

                          <div className="space-y-2 mb-4">
                            <div className="flex items-center text-gray-600 dark:text-gray-300">
                              <DollarSign className="w-4 h-4 mr-2" />
                              <span>{asset.hourlyRate} ETH/hour</span>
                            </div>
                            <div className="flex items-center text-gray-600 dark:text-gray-300">
                              <Clock className="w-4 h-4 mr-2" />
                              <span>{asset.totalUsageHours} hours total usage</span>
                            </div>
                          </div>

                          {asset.status === 0 && (
                            <button
                              onClick={() => toast.success('Booking feature coming soon!')}
                              className="w-full btn-primary"
                            >
                              Book Asset
                            </button>
                          )}

                          {asset.status === 1 && (
                            <button disabled className="w-full bg-gray-300 text-gray-600 py-2 px-4 rounded-lg cursor-not-allowed">
                              Currently In Use
                            </button>
                          )}
                        </div>
                      );
                    })}
                </div>
              )}
            </>
          )}
        </main>
      </div>
    </>
  );
}
