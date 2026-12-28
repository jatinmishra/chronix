export const PageHeader = ({ title, subtitle, action }: { title: string; subtitle: string; action?: React.ReactNode }) => (
    <header className="mb-8 flex flex-wrap items-end justify-between gap-4">
        <div>
            <h1 className="text-2xl font-bold sm:text-3xl">{title}</h1>
            <p className="mt-1 text-muted-foreground">{subtitle}</p>
        </div>
        {action}
    </header>
);
