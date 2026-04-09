#!/usr/bin/env python3
"""
Reads the raw Ergast F1 CSVs from ../raw/ and writes normalized,
Neo4j-friendly CSVs into ../import/.

Node files   -> nodes_<type>.csv
Rel files    -> rels_<subject>_<object>.csv

Usage:
    python normalize_dataset.py
"""

import csv
import os

RAW = os.path.join(os.path.dirname(__file__), '..', 'raw')
OUT = os.path.join(os.path.dirname(__file__), '..', 'import')
os.makedirs(OUT, exist_ok=True)

NULL = {'NULL', '\\N', '', None}


def read_raw(name):
    path = os.path.join(RAW, f'{name}.csv')
    with open(path, newline='', encoding='utf-8') as f:
        return list(csv.DictReader(f))


def write_csv(name, fieldnames, rows):
    path = os.path.join(OUT, f'{name}.csv')
    with open(path, 'w', newline='', encoding='utf-8') as f:
        w = csv.DictWriter(f, fieldnames=fieldnames)
        w.writeheader()
        w.writerows(rows)
    print(f'  {name}.csv -> {len(rows)} rows')


def clean(val):
    return '' if val in NULL else val.strip()


# ── Nodes ────────────────────────────────────────────────────────────

def export_seasons():
    rows = read_raw('seasons')
    out = [{'year:ID(Season-ID)': r['year'], 'url': clean(r['url'])} for r in rows]
    write_csv('nodes_seasons', ['year:ID(Season-ID)', 'url'], out)


def export_circuits():
    rows = read_raw('circuits')
    out = []
    for r in rows:
        out.append({
            'circuitId:ID(Circuit-ID)': r['circuitId'],
            'ref': clean(r['circuitRef']),
            'name': clean(r['name']),
            'location': clean(r['location']),
            'country': clean(r['country']),
            'lat:float': clean(r['lat']),
            'lng:float': clean(r['lng']),
            'alt:int': clean(r['alt']) if clean(r['alt']) else '',
            'url': clean(r['url']),
        })
    write_csv('nodes_circuits', list(out[0].keys()), out)


def export_constructors():
    rows = read_raw('constructors')
    out = []
    for r in rows:
        out.append({
            'constructorId:ID(Constructor-ID)': r['constructorId'],
            'ref': clean(r['constructorRef']),
            'name': clean(r['name']),
            'nationality': clean(r['nationality']),
            'url': clean(r['url']),
        })
    write_csv('nodes_constructors', list(out[0].keys()), out)


def export_drivers():
    rows = read_raw('drivers')
    out = []
    for r in rows:
        out.append({
            'driverId:ID(Driver-ID)': r['driverId'],
            'ref': clean(r['driverRef']),
            'number': clean(r['number']),
            'code': clean(r['code']),
            'forename': clean(r['forename']),
            'surname': clean(r['surname']),
            'name': f"{clean(r['forename'])} {clean(r['surname'])}".strip(),
            'dob': clean(r['dob']),
            'nationality': clean(r['nationality']),
            'url': clean(r['url']),
        })
    write_csv('nodes_drivers', list(out[0].keys()), out)


def export_races():
    rows = read_raw('races')
    out = []
    for r in rows:
        out.append({
            'raceId:ID(Race-ID)': r['raceId'],
            'year:int': clean(r['year']),
            'round:int': clean(r['round']),
            'name': clean(r['name']),
            'date': clean(r['date']),
            'time': clean(r.get('time', '')),
            'url': clean(r['url']),
        })
    write_csv('nodes_races', list(out[0].keys()), out)


def export_status():
    rows = read_raw('status')
    out = [{'statusId:ID(Status-ID)': r['statusId'], 'status': clean(r['status'])} for r in rows]
    write_csv('nodes_status', ['statusId:ID(Status-ID)', 'status'], out)


# ── Relationships ────────────────────────────────────────────────────

def export_race_circuit():
    """Race -[:HELD_AT]-> Circuit"""
    rows = read_raw('races')
    out = [{':START_ID(Race-ID)': r['raceId'], ':END_ID(Circuit-ID)': r['circuitId']} for r in rows]
    write_csv('rels_race_circuit', [':START_ID(Race-ID)', ':END_ID(Circuit-ID)'], out)


def export_race_season():
    """Race -[:PART_OF_SEASON]-> Season"""
    rows = read_raw('races')
    out = [{':START_ID(Race-ID)': r['raceId'], ':END_ID(Season-ID)': r['year']} for r in rows]
    write_csv('rels_race_season', [':START_ID(Race-ID)', ':END_ID(Season-ID)'], out)


def export_results():
    """Driver -[:RACED_IN {props}]-> Race  (with constructor, position, points, etc.)"""
    rows = read_raw('results')
    out = []
    for r in rows:
        out.append({
            ':START_ID(Driver-ID)': r['driverId'],
            ':END_ID(Race-ID)': r['raceId'],
            'constructorId': clean(r['constructorId']),
            'grid:int': clean(r['grid']),
            'position': clean(r['position']),
            'positionOrder:int': clean(r['positionOrder']),
            'points:float': clean(r['points']),
            'laps:int': clean(r['laps']),
            'time': clean(r['time']),
            'milliseconds': clean(r['milliseconds']),
            'fastestLapTime': clean(r.get('fastestLapTime', '')),
            'fastestLapSpeed': clean(r.get('fastestLapSpeed', '')),
            'rank': clean(r.get('rank', '')),
            'statusId': clean(r['statusId']),
        })
    write_csv('rels_driver_race', list(out[0].keys()), out)


def export_qualifying():
    """Driver -[:QUALIFIED_IN {props}]-> Race"""
    rows = read_raw('qualifying')
    out = []
    for r in rows:
        out.append({
            ':START_ID(Driver-ID)': r['driverId'],
            ':END_ID(Race-ID)': r['raceId'],
            'constructorId': clean(r['constructorId']),
            'position:int': clean(r['position']),
            'q1': clean(r['q1']),
            'q2': clean(r['q2']),
            'q3': clean(r['q3']),
        })
    write_csv('rels_driver_qualifying', list(out[0].keys()), out)


def export_pitstops():
    """Driver -[:PIT_STOPPED {props}]-> Race"""
    rows = read_raw('pitStops')
    out = []
    for r in rows:
        out.append({
            ':START_ID(Driver-ID)': r['driverId'],
            ':END_ID(Race-ID)': r['raceId'],
            'stop:int': clean(r['stop']),
            'lap:int': clean(r['lap']),
            'time': clean(r['time']),
            'duration': clean(r['duration']),
            'milliseconds:int': clean(r['milliseconds']),
        })
    write_csv('rels_driver_pitstop', list(out[0].keys()), out)


def export_driver_constructor():
    """Driver -[:DROVE_FOR]-> Constructor  (deduplicated from results)"""
    rows = read_raw('results')
    seen = set()
    out = []
    for r in rows:
        key = (r['driverId'], r['constructorId'])
        if key not in seen:
            seen.add(key)
            out.append({':START_ID(Driver-ID)': r['driverId'], ':END_ID(Constructor-ID)': r['constructorId']})
    write_csv('rels_driver_constructor', [':START_ID(Driver-ID)', ':END_ID(Constructor-ID)'], out)


def export_constructor_race():
    """Constructor -[:ENTERED]-> Race  (from constructorResults)"""
    rows = read_raw('constructorResults')
    out = []
    for r in rows:
        out.append({
            ':START_ID(Constructor-ID)': r['constructorId'],
            ':END_ID(Race-ID)': r['raceId'],
            'points:float': clean(r['points']),
        })
    write_csv('rels_constructor_race', list(out[0].keys()), out)


def export_laptimes():
    """Driver -[:LAP_TIME {props}]-> Race"""
    rows = read_raw('lapTimes')
    out = []
    for r in rows:
        out.append({
            ':START_ID(Driver-ID)': r['driverId'],
            ':END_ID(Race-ID)': r['raceId'],
            'lap:int': clean(r['lap']),
            'position:int': clean(r['position']),
            'time': clean(r['time']),
            'milliseconds:int': clean(r['milliseconds']),
        })
    write_csv('rels_driver_laptime', list(out[0].keys()), out)


# ── Main ─────────────────────────────────────────────────────────────

if __name__ == '__main__':
    print('Exporting nodes...')
    export_seasons()
    export_circuits()
    export_constructors()
    export_drivers()
    export_races()
    export_status()

    print('\nExporting relationships...')
    export_race_circuit()
    export_race_season()
    export_results()
    export_qualifying()
    export_pitstops()
    export_driver_constructor()
    export_constructor_race()
    export_laptimes()

    print('\nDone!')
