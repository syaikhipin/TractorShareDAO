import { getDefaultWallets } from '@rainbow-me/rainbowkit';
import { configureChains, createConfig } from 'wagmi';
import { polygon, polygonMumbai, gnosis, localhost } from 'wagmi/chains';
import { publicProvider } from 'wagmi/providers/public';
import { jsonRpcProvider } from 'wagmi/providers/jsonRpc';

// Configure chains
export const { chains, publicClient, webSocketPublicClient } = configureChains(
  [
    polygon,
    polygonMumbai,
    gnosis,
    ...(process.env.NODE_ENV === 'development' ? [localhost] : []),
  ],
  [
    jsonRpcProvider({
      rpc: (chain) => {
        if (chain.id === polygon.id) {
          return { http: process.env.NEXT_PUBLIC_POLYGON_RPC || 'https://polygon-rpc.com' };
        }
        if (chain.id === gnosis.id) {
          return { http: process.env.NEXT_PUBLIC_GNOSIS_RPC || 'https://rpc.gnosischain.com' };
        }
        return { http: chain.rpcUrls.default.http[0] };
      },
    }),
    publicProvider(),
  ]
);

// Configure wallets
const { connectors } = getDefaultWallets({
  appName: 'TractorShare DAO',
  projectId: process.env.NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID || 'demo',
  chains,
});

// Create wagmi config
export const wagmiConfig = createConfig({
  autoConnect: true,
  connectors,
  publicClient,
  webSocketPublicClient,
});
