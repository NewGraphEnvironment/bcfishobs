-- Create the empty source observation table.
-- This is equivalent to: bcdata bc2pg -e -c 1 whse_fish.fiss_fish_obsrvtn_pnt_sp
-- Shipping the DDL directly avoids the bcdata Python dependency for setup.
-- Schema matches the BC Data Catalogue WFS layer definition.

CREATE SCHEMA IF NOT EXISTS whse_fish;

CREATE TABLE IF NOT EXISTS whse_fish.fiss_fish_obsrvtn_pnt_sp (
  fish_observation_point_id numeric PRIMARY KEY,
  wbody_id                  numeric,
  species_code              character varying(6),
  agency_id                 numeric,
  point_type_code           character varying(20),
  observation_date          date,
  agency_name               character varying(60),
  source                    character varying(1000),
  source_ref                character varying(4000),
  utm_zone                  integer,
  utm_easting               integer,
  utm_northing              integer,
  activity_code             character varying(100),
  activity                  character varying(300),
  life_stage_code           character varying(100),
  life_stage                character varying(300),
  species_name              character varying(60),
  waterbody_identifier      character varying(9),
  waterbody_type            character varying(20),
  gazetted_name             character varying(30),
  new_watershed_code        character varying(56),
  trimmed_watershed_code    character varying(56),
  acat_report_url           character varying(254),
  feature_code              character varying(10),
  geom                      geometry(MultiPoint, 3005)
);
