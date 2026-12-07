import { PageSkeleton } from "@/components/layout/page-skeleton";

export default function CatalogoLoading() {
  return <PageSkeleton cards={4} rows={5} />;
}
