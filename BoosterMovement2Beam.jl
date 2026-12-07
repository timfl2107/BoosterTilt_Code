using XIMC
using PyCall
using Plots
using JLD2
using HDF5
pushfirst!(PyVector(pyimport("sys")."path"), pwd())
picoFunctions = pyimport("pico_utilities")
importlib = pyimport("importlib")
importlib.reload(picoFunctions)
ps5000 = pyimport("picosdk.ps5000a")
ps = ps5000.ps5000a

# connect motors
ENV["PATH"] *= ";C:/Users/fleischmann/XIMC_DLL/win64"
setBindyKey("keyfile.sqlite")
D = requestDevices("134.61.12.184","Alexanderson")
pos = getPos(D)[1]

# measurement parameters
V_range_A    = ps.PS5000A_RANGE["PS5000A_2V"]
V_range_B   = ps.PS5000A_RANGE["PS5000A_500MV"]

sample_interval_ns = 100000
sample_freq = 1 / (sample_interval_ns* 1e-9)
n_samples_max = 20_000_000

n_measurements = 1
step       = Int32(40_040)
micro_step = Int32(0)
setSpeed(D[1], 1000)
commandMove(D[1], step, micro_step)
commandWaitForStop(D)
getPos(D)
speed = 5
setSpeed(D[1], speed)

all_dataA = []
all_dataB = []
all_time = []

# Without moving backwards between measurements
for i in 1:n_measurements
    println("\nMeasurement $i / $n_measurements")
    step += 10

    picoFunctions.setup_2stream(V_range_A,V_range_B, sample_interval_ns, n_samples_max, coupling=1)
    sleep(0.3)

    commandMove(D[1], step, micro_step)
    sleep(0.5)

    commandWaitForStop(D)

    sleep(0.4)
    picoFunctions.poll2()

    dataA, dataB = picoFunctions.stop_2stream()
    dt = 1e-9 * sample_interval_ns
    t = collect(range(0, step=dt, length=length(dataA)))
    voltA = picoFunctions.adc2V(dataA, V_range_A)
    voltB =  picoFunctions.adc2V(dataB, V_range_B)
    
    push!(all_dataA, voltA)
    push!(all_dataB, voltB)
    push!(all_time, t)

    #sleep(2) # for motor to relax
end


step1 = Int32(40_040)
step2 = Int32(41_040)
for i in 1:n_measurements
    println("\nMeasurement $i / $n_measurements")

    setSpeed(D[1], 500)
    commandMove(D[1], step1, micro_step)
    commandWaitForStop(D)
    setSpeed(D[1], speed)
    sleep(2)
    picoFunctions.setup_2stream(V_range_A,V_range_B, sample_interval_ns, n_samples_max, coupling=1)
    sleep(0.3)

    commandMove(D[1], step2, micro_step)
    sleep(0.5)

    commandWaitForStop(D)

    sleep(0.4)
    picoFunctions.poll2()

    dataA, dataB = picoFunctions.stop_2stream()
    dt = 1e-9 * sample_interval_ns
    t = collect(range(0, step=dt, length=length(dataA)))
    voltA = picoFunctions.adc2V(dataA, V_range_A)
    voltB =  picoFunctions.adc2V(dataB, V_range_B)
    
    push!(all_dataA, voltA)
    push!(all_dataB, voltB)
    push!(all_time, t)

    #sleep(2) # for motor to relax
end

#Plotting of measured signal

"""
plot(all_time[1][1:20:end],all_dataB[1][1:20:end])
plot(all_time[1][1:20:end],all_dataA[1][1:20:end])
plot(all_time[1],all_dataB[1])

start1 = 21000; start2 = 27000
[start1:start2]
plot(all_time[1][start1:start2], all_dataA[1][start1:start2], xlabel = "time [s]", ylabel = "Voltage [V]", label = "")

middle1 = 45000; middle2 = 49600
plot(all_time[1][middle1:middle2], all_dataA[1][middle1:middle2], xlabel = "time [s]", ylabel = "Voltage [V]", label = "")


end1 = 368000; end2 = 382000
end0 = 58000; end01 = 72000
plot(all_time[1][end0:end01], all_dataB[1][end1:end2], xlabel = "time [s]", ylabel = "Voltage [V]", label = "")
plot!(all_time[1][end0:end01], all_dataB[1][end0:end01], xlabel = "time [s]", ylabel = "Voltage [V]", label = "")


plot(all_time[1][end0:end01], all_dataA[1][end1:end2], xlabel = "time [s]", ylabel = "Voltage [V]", label = "")
plot!(all_time[1][end0:end01], all_dataA[1][end0:end01], xlabel = "time [s]", ylabel = "Voltage [V]", label = "")
"""

savefile = "tilt_measurement_y_8_1000.h5"
h5open(savefile, "w") do f
    for i in 1:n_measurements
        f["measurementA_$i/voltage"] = all_dataA[i]
        f["measurementB_$i/voltage"] = all_dataB[i]
        f["measurement_$i/time"]    = all_time[i]
    end
    f["sample_interval_ns"]  = Float64(sample_interval_ns)
    f["speed"]               = speed
    f["V_range_A"]             = V_range_A
    f["V_range_B"]             = V_range_B

end
println("\nSaved $n_measurements measurements to $savefile")
