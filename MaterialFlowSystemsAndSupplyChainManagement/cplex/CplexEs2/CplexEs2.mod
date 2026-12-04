/*********************************************
 * Lecture 15 - AGV fleet design
 * Goal: decide how many EMPTY trips each AGV makes between the nodes,
 * so as to minimize the total time spent travelling empty.
 * Then: size the AGV fleet.
 *********************************************/

//DEFINE THE INPUT DATA (the actual values are in the .dat file)

int n = ...;                // total number of nodes: A,B,C,D,E,F  ->  n = 6
range v = 1..n;             // nodes from 1 to n (1=A, 2=B, 3=C, 4=D, 5=E, 6=F)

int t[v][v] = ...;          // t[i][j] = travel time matrix value from node i to node j

int a[v] = ...;             // a[i] = number of EMPTY AGVs that LEAVE node i (NF > 0)

int b[v] = ...;             // b[i] = number of EMPTY AGVs NEEDED at node i (NF < 0)

//---------------------------------//
// DATA FOR FLEET SIZING
int f[v][v] = ...;          // LOADED flow matrix (number of loaded trips from i to j per shift)
int T = 28800;              // shift seconds per AGV: 8 hours x 3600
float A = 0.95;             // vehicle availability: 95% of the shift is usable
float c = 1.6;              // conversion: matrix value / c = seconds
int tload = 20;             // loading time per loaded trip (s)
int tunload = 20;           // unloading time per loaded trip (s)
int tfix = tload + tunload; // fixed time per loaded trip: 20 s + 20 s = 40 s
//---------------------------------//

//DECLARATION OF THE VARIABLES

dvar int+ x[v][v];          // x[i][j] = number of empty trips from node i to node j (integer, >= 0)

dvar int+ deltaH;           // empty trips cost in matrix units (to be minimized)

//FORMULATION OF THE MATHEMATICAL MODEL

minimize deltaH;            // objective function: as little empty time as possible

subject to {

  // deltaH = sum over all pairs (i,j) of (empty trips i->j) x (matrix value i->j)
  deltaH == sum(i in v, j in v) x[i][j] * t[i][j];

  forall(i in v) {

    // OUTFLOW: the empty AGVs leaving node i must be exactly a[i]
    sum(j in v) x[i][j] == a[i];

    // INFLOW: the empty AGVs arriving at node i must be exactly b[i]
    sum(j in v) x[j][i] == b[i];
  }
}

//PRINT THE SOLUTION (runs after CPLEX has solved the model)

execute ShowSolution {

  for (var i in v)
    for (var j in v)
      if (x[i][j] > 0)
        writeln("The empty trips between node " + i + " and node " + j + " are: " + x[i][j]);

  // ---- FLEET SIZING ----
  var nTrips = 0;                      // total number of loaded trips
  var Tmatrix = 0;                     // loaded trips cost in matrix units
  for (var i in v)
    for (var j in v) {
      Tmatrix = Tmatrix + f[i][j] * t[i][j];
      nTrips = nTrips + f[i][j];
    }

  var TL = Tmatrix / c + nTrips * tfix;         // T_L: loaded time (loaded travel + loading/unloading)
  var TU = deltaH / c;                          // T_U: unloaded time (empty travel)
  var Ttot = TL + TU;                           // total time = T_L + T_U

  var Tuseful = T * A;                          // useful time per AGV: 28800 x 0.95 = 27360 s
  var N = Ttot / Tuseful;                       // AGVs needed (not rounded)
  var Nfleet = Opl.ceil(N);                     // AGVs needed (rounded up)
  var U = Ttot / (Nfleet * Tuseful);            // fleet utilization

  writeln("T_L (loaded time): " + TL);
  writeln("T_U (unloaded time): " + TU);
  writeln("T_tot (T_L + T_U): " + Ttot);
  writeln("Useful time per AGV (with availability): " + Tuseful);
  writeln("AGVs needed (exact): " + N);
  writeln("AGVs needed (rounded up): " + Nfleet);
  writeln("Utilization: " + (U * 100) + " %");
}