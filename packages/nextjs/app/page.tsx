"use client";

import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const CHARITY_ADDRESS = "0xc90ab2035c0FB846D8Ec258be9c9B54B129B0b9b";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const { data: totalDonated } = useScaffoldReadContract({ contractName: "CLAWDCharity", functionName: "totalDonated" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDCharity", functionName: "totalBurned" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, CHARITY_ADDRESS] });
  const { writeContractAsync: writeCharity } = useScaffoldWriteContract("CLAWDCharity");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");
  const { data: campaignEvents } = useScaffoldEventHistory({ contractName: "CLAWDCharity", eventName: "CampaignCreated", fromBlock: 0n, watch: true });
  const needsApproval = !allowance || allowance < parseUnits("100000", 18);

  const campaigns = (campaignEvents || []).map(e => ({
    id: Number((e.args as any).id || 0), name: (e.args as any).name || "",
    beneficiary: (e.args as any).beneficiary, goal: (e.args as any).goal || 0n,
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">💝</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Charity</h2>
          <p className="opacity-60">Donate CLAWD. 2% burned. 98% to the cause.</p>
        </div>
        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold text-success">{formatClawd(totalDonated)}</p><p className="text-xs opacity-60">Donated 💝</p></div>
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p><p className="text-xs opacity-60">Burned 🔥</p></div>
        </div>
        {address && needsApproval && <button className="btn btn-warning w-full mb-6" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [CHARITY_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve</button>}
        {campaigns.length === 0 ? (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40"><p className="text-4xl mb-2">💝</p><p>No campaigns yet.</p></div>
        ) : (
          <div className="space-y-3">{campaigns.map(c => (
            <div key={c.id} className="bg-base-200 rounded-xl p-4">
              <p className="font-bold mb-1">{c.name}</p>
              <div className="flex justify-between items-center"><span className="text-sm">Goal: {formatClawd(c.goal)}</span><Address address={c.beneficiary} /></div>
              {address && !needsApproval && <button className="btn btn-primary btn-sm mt-2" onClick={async () => { try { await writeCharity({ functionName: "donate", args: [BigInt(c.id), parseUnits("1000", 18)] }); } catch {} }}>Donate 1K CLAWD</button>}
            </div>
          ))}</div>
        )}
      </div>
    </div>
  );
};
export default Home;
