-- PostGIS must be installed in public for this initial version.
CREATE FUNCTION pggis.geometry_from_text(wkt text, srid integer)
RETURNS public.geometry LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
SET search_path=pg_catalog AS $$ SELECT public.ST_GeomFromText(wkt,srid) $$;
CREATE FUNCTION pggis.geography_from_text(wkt text, srid integer)
RETURNS public.geography LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
SET search_path=pg_catalog AS $$ SELECT public.ST_GeomFromText(wkt,srid)::public.geography $$;
CREATE FUNCTION pggis.distance(a public.geometry,b public.geometry)
RETURNS double precision LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
SET search_path=pg_catalog AS $$ SELECT public.ST_Distance(a,b) $$;
CREATE FUNCTION pggis.distance(a public.geography,b public.geography)
RETURNS double precision LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
SET search_path=pg_catalog AS $$ SELECT public.ST_Distance(a,b) $$;
CREATE FUNCTION pggis.intersects(a public.geometry,b public.geometry)
RETURNS boolean LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
SET search_path=pg_catalog AS $$ SELECT public.ST_Intersects(a,b) $$;
CREATE FUNCTION pggis.buffer(a public.geometry,radius double precision)
RETURNS public.geometry LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
SET search_path=pg_catalog AS $$ SELECT public.ST_Buffer(a,radius) $$;
CREATE FUNCTION pggis.transform(a public.geometry,srid integer)
RETURNS public.geometry LANGUAGE sql STABLE STRICT
SET search_path=pg_catalog AS $$ SELECT public.ST_Transform(a,srid) $$;
