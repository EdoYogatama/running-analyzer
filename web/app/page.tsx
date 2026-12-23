import HealthStatus from "@/components/health-status";

export default function home() {
  return (
    <main className="mx-auto max-w-md p-8">
      <h1 className="text-2xl font-semibold">Running Analyzer</h1>
      <HealthStatus />
    </main>
  );
}
