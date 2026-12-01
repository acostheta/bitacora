"use client";

import { buttonClasses } from "@/components/ui/button";

export function ConfirmSubmit({
  children,
  message = "¿Confirmás esta acción?",
  variant = "danger",
  className,
  formAction,
}: {
  children: React.ReactNode;
  message?: string;
  variant?: "danger" | "outline" | "ghost";
  className?: string;
  formAction?: (formData: FormData) => void | Promise<void>;
}) {
  return (
    <button
      type="submit"
      formAction={formAction}
      className={buttonClasses({ variant, size: "sm", className })}
      onClick={(event) => {
        if (!window.confirm(message)) {
          event.preventDefault();
        }
      }}
    >
      {children}
    </button>
  );
}
