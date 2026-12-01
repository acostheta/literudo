-- La fecha pública de una obra es la última vez que se aprobó o se publicó.
-- `reviewed_at` es esa marca: el admin la pone al aprobar (clearReviewFlag
-- también) y este trigger la refresca en cada transición a `publicado`,
-- incluido el alta directa. Despublicar o editar no la tocan.
--
-- Reemplaza la versión de 20261116210314_gallery_child_review.sql; el resto de
-- reglas de revisión quedan igual.

CREATE OR REPLACE FUNCTION public.enforce_content_review()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
  admin boolean := public.is_admin();
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NOT admin AND NEW.status NOT IN ('borrador', 'en_revision') THEN
      RAISE EXCEPTION 'Solo un Administrador puede aprobar o publicar'
        USING ERRCODE = '42501';
    END IF;
    NEW.needs_review := false;
    NEW.reviewed_by := NULL;
    NEW.reviewed_at := CASE WHEN NEW.status = 'publicado' THEN now() END;
    NEW.review_note := NULL;
    RETURN NEW;
  END IF;

  IF NEW.status IS DISTINCT FROM OLD.status THEN
    IF NOT admin AND NOT (
      (OLD.status = 'borrador'  AND NEW.status = 'en_revision') OR
      (OLD.status = 'rechazado' AND NEW.status = 'en_revision') OR
      (OLD.status = 'aprobado'  AND NEW.status = 'publicado') OR
      (OLD.status = 'publicado' AND NEW.status = 'aprobado')
    ) THEN
      RAISE EXCEPTION 'Solo un Administrador puede aprobar o rechazar'
        USING ERRCODE = '42501';
    END IF;
  END IF;

  IF NOT admin THEN
    NEW.reviewed_by := OLD.reviewed_by;
    NEW.reviewed_at := OLD.reviewed_at;
    NEW.review_note := OLD.review_note;

    IF (OLD.status IN ('aprobado', 'publicado')
        AND NEW.status IN ('aprobado', 'publicado')
        AND (
          NEW.title IS DISTINCT FROM OLD.title
          OR NEW.slug IS DISTINCT FROM OLD.slug
          OR to_jsonb(NEW)->>'excerpt' IS DISTINCT FROM to_jsonb(OLD)->>'excerpt'
          OR to_jsonb(NEW)->>'description' IS DISTINCT FROM to_jsonb(OLD)->>'description'
          OR to_jsonb(NEW)->>'content' IS DISTINCT FROM to_jsonb(OLD)->>'content'
        ))
       OR (NEW.needs_review AND NOT OLD.needs_review) THEN
      NEW.needs_review := true;
    ELSE
      NEW.needs_review := OLD.needs_review;
    END IF;
  END IF;

  -- Publicar actualiza la fecha pública, venga del autor o del admin.
  IF NEW.status = 'publicado' AND NEW.status IS DISTINCT FROM OLD.status THEN
    NEW.reviewed_at := now();
  END IF;

  RETURN NEW;
END;
$$;
