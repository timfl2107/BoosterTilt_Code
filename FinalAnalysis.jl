using HDF5
using Plots
using Statistics
using FFTW
include("AnalysisUtilities.jl")
using LsqFit
using LaTeXStrings
#using CairoMakie

# example measurement short 
time_ex = Vector{Vector{Float64}}()
voltage_ex = Vector{Vector{Float64}}()

h5open("fringe_measurements_slow.h5","r") do f
    n = length(keys(f))-3
    for i in 1:n
        push!(voltage_ex, read(f["measurement_$i/voltage"]))

        push!(time_ex, read(f["measurement_$i/time"]))
    end
end

t = time_ex[7]
V = voltage_ex[7]
p1 = plot(t,V, xlabel = "Time [s]",ylabel = "Voltage [V]", label = "Diode Voltage")
p2 = plot(t[50_000:65_000], V[50_000:65_000], xlabel = "Time [s]",ylabel = "Voltage [V]", label = "Diode Voltage")
p = plot(p1,p2, layout = (2,1), size = (900,600),left_margin = 3Plots.mm)
display(p)


fig = Figure(size = (1000, 450))

ax1 = Axis(fig[1, 1], xlabel = "Time [s]", ylabel = "Voltage [V]")
ax2 = Axis(fig[1, 2], xlabel = "Time [s]")

julia_blau = RGBf(0.0, 0.6056031704619725, 0.9786801190138923)
lines!(ax1, t[16_000:41_000], V[16_000:41_000], label = "Diode Voltage", color = julia_blau)
lines!(ax2, t[111_000:136_000], V[111_000:136_000], label = "Diode Voltage", color = julia_blau)
CairoMakie.xlims!(ax1, t[16000], t[41_000])
CairoMakie.xlims!(ax2, t[111000], t[136_000])
linkyaxes!(ax1, ax2)
hideydecorations!(ax2, grid = false)
colgap!(fig.layout, 1, 5)         
fig
save("diode_V_start_end.pdf", fig)

# ex bandpass
freq_ex = 1 /(t[2]-t[1])
V_BP = bandpass_filter(V,15,35,freq_ex)
plot(t,V_BP, label = "Filtered Signal", xlabel = "Time [s]",ylabel = "Voltage [V]", size = (700,400), left_margin = 2Plots.mm)


# main measurements
all_voltageA_x1 = Vector{Vector{Float64}}()
all_voltageB_x1 = Vector{Vector{Float64}}()
all_time_x1    = Vector{Vector{Float64}}()

h5open("tilt_measurement_x_9_1000_reallygood.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_x1, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_x1, read(f["measurementB_$i/voltage"]))

        push!(all_time_x1, read(f["measurement_$i/time"]))
    end
end

h5open("tilt_measurement_x_9_1000_reallygood.h5", "r") do file
    println(keys(file))
    global sample_freq = 1 / (read(file["sample_interval_ns"]) * 1e-9)
end

h5open("tilt_measurement_x_9_1000_reallygood.h5", "r") do file
    
end

all_voltageA_x1b = Vector{Vector{Float64}}()
all_voltageB_x1b = Vector{Vector{Float64}}()
all_time_x1b    = Vector{Vector{Float64}}()

h5open("tilt_measurement_x_10_1000.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_x1b, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_x1b, read(f["measurementB_$i/voltage"]))

        push!(all_time_x1b, read(f["measurement_$i/time"]))
    end
end

all_voltageA_x1c = Vector{Vector{Float64}}()
all_voltageB_x1c = Vector{Vector{Float64}}()
all_time_x1c    = Vector{Vector{Float64}}()

h5open("tilt_measurement_x_5_1000_good.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_x1c, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_x1c, read(f["measurementB_$i/voltage"]))

        push!(all_time_x1c, read(f["measurement_$i/time"]))
    end
end

all_voltageA_x2 = Vector{Vector{Float64}}()
all_voltageB_x2 = Vector{Vector{Float64}}()
all_time_x2    = Vector{Vector{Float64}}()

h5open("tilt_measurement_x_19_1000_41040.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_x2, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_x2, read(f["measurementB_$i/voltage"]))

        push!(all_time_x2, read(f["measurement_$i/time"]))
    end
end

all_voltageA_x3 = Vector{Vector{Float64}}()
all_voltageB_x3 = Vector{Vector{Float64}}()
all_time_x3    = Vector{Vector{Float64}}()

h5open("tilt_measurement_x_15_1000_42040.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_x3, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_x3, read(f["measurementB_$i/voltage"]))

        push!(all_time_x3, read(f["measurement_$i/time"]))
    end
end

all_time_x = vcat(all_time_x1,all_time_x1c,all_time_x2,all_time_x3)
all_voltageA_x = vcat(all_voltageA_x1, all_voltageA_x1c, all_voltageA_x2, all_voltageA_x3)
all_voltageB_x = vcat(all_voltageB_x1, all_voltageB_x1c, all_voltageB_x2, all_voltageB_x3)


all_voltageA_y1a = Vector{Vector{Float64}}()
all_voltageB_y1a = Vector{Vector{Float64}}()
all_time_y1a   = Vector{Vector{Float64}}()

h5open("tilt_measurement_y_8_1000.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_y1a, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_y1a, read(f["measurementB_$i/voltage"]))

        push!(all_time_y1a, read(f["measurement_$i/time"]))
    end
end

all_voltageA_y1b = Vector{Vector{Float64}}()
all_voltageB_y1b = Vector{Vector{Float64}}()
all_time_y1b   = Vector{Vector{Float64}}()

h5open("tilt_measurement_y_14_1000.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_y1b, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_y1b, read(f["measurementB_$i/voltage"]))

        push!(all_time_y1b, read(f["measurement_$i/time"]))
    end
end

all_voltageA_y2 = Vector{Vector{Float64}}()
all_voltageB_y2 = Vector{Vector{Float64}}()
all_time_y2   = Vector{Vector{Float64}}()

h5open("tilt_measurement_y_12_1000_41040.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_y2, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_y2, read(f["measurementB_$i/voltage"]))

        push!(all_time_y2, read(f["measurement_$i/time"]))
    end
end


all_voltageA_y2 = Vector{Vector{Float64}}()
all_voltageB_y2 = Vector{Vector{Float64}}()
all_time_y2   = Vector{Vector{Float64}}()

h5open("tilt_measurement_y_12_1000_41040.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_y2, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_y2, read(f["measurementB_$i/voltage"]))

        push!(all_time_y2, read(f["measurement_$i/time"]))
    end
end


all_voltageA_y2m = Vector{Vector{Float64}}()
all_voltageB_y2m = Vector{Vector{Float64}}()
all_time_y2m   = Vector{Vector{Float64}}()

h5open("tilt_measurement_y_6_minus1000_42040.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_y2m, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_y2m, read(f["measurementB_$i/voltage"]))

        push!(all_time_y2m, read(f["measurement_$i/time"]))
    end
end

all_voltageA_y3 = Vector{Vector{Float64}}()
all_voltageB_y3 = Vector{Vector{Float64}}()
all_time_y3   = Vector{Vector{Float64}}()

h5open("tilt_measurement_y_12_1000_43040.h5","r") do f
    n = div(length(keys(f)),3)-1
    for i in 1:n
        push!(all_voltageA_y3, read(f["measurementA_$i/voltage"]))
        push!(all_voltageB_y3, read(f["measurementB_$i/voltage"]))

        push!(all_time_y3, read(f["measurement_$i/time"]))
    end
end


all_time_y = vcat(all_time_y1a,all_time_y1b,all_time_y2, all_time_y2m, all_time_y3)
all_voltageA_y = vcat(all_voltageA_y1a, all_voltageA_y1b, all_voltageA_y2, all_voltageA_y2m, all_voltageA_y3)
all_voltageB_y = vcat(all_voltageB_y1a, all_voltageB_y1b, all_voltageB_y2, all_voltageB_y2m, all_voltageB_y3)


### Plot raw data

t = all_time_x[1]
VA = all_voltageA_x[1]
VB = all_voltageB_x[1]

# Total

plot_rawAB_low(t,VA,VB)

# Zoomed
zoom_start = 600_000; zoom_end = 607_000
plot_rawAB(t[zoom_start:zoom_end], VA[zoom_start:zoom_end], VB[zoom_start:zoom_end])


### Bandpass filter

# raw

VA_bp = bandpass_filter(VA,15,35,10000)
VB_bp = bandpass_filter(VB,15,35,10000)
plot_rawAB_low(t,VA_bp,VB_bp) # hier evtl noch besser farben ändern bzw label

# With variable threshold
max_iA, min_iA, filteredA, max_thA, min_thA = peak_analysis(t, VA,15,35,0.002,sample_freq; N_recent = 20, factor = 0.2)
max_iB, min_iB, filteredB, max_thB, min_thB = peak_analysis(t, VB,15,35,0.002,sample_freq; N_recent = 20, factor = 0.2)


# For multiple measurements

# x1: factor 0.4 both, first_threshold = 0.002 for A, 0.0008 for B
# x1c: fatcorA = 0.3, factorB = 0.15, threshold s.o. #a for A & B = [3]
    #ex. bad: 0.2 , 0.4 , 0.0005 , 0.005
# x2: factor A = 0.15, factorB = 0.2, th 0.002 each
# x3: factor A = 0.25; factor B = 0.4; thA = 0.0025; thB = 0.0004; # A&B = [1]
# y1a: factor = 0.4, first_threshold = 0.0025 for A, 0.0015 for B  #a=[2,3,6]
# y2: factor = 0.4, first_threshold = 0.0025 for A, 0.0008 for B
# y2m: same y2, #a = [3]
#y3: same y2, #a = [1,3,4,5]
n_maximaA = []; n_minimaA = []
n_maximaB = []; n_minimaB = []
length(all_time_x1c)


for i in (32:37)
    t = all_time_y[i]
    VA = all_voltageA_y[i]
    VB = all_voltageB_y[i]

    max_iA, min_iA, filteredA, max_thA, min_thA = peak_analysis(t, VA,15,35,0.0025,sample_freq; N_recent = 20, factor = 0.4)
    max_iB, min_iB, filteredB, max_thB, min_thB = peak_analysis(t, VB,15,35,0.0008,sample_freq; N_recent = 20, factor = 0.3)

    #plot_peak_ana(t, filteredA, filteredB, max_iA, min_iA, max_thA, min_thA, max_iB, min_iB, max_thB, min_thB)
    
    t_start1 = 0.3
    t_start2 = 0.6
    t_end1 = 200.35
    t_end2 = 200.65
    #plot_peak_ana_start_end(t, filteredA, filteredB, max_iA, min_iA, max_thA, min_thA, max_iB, min_iB, max_thB, min_thB,t_start1, t_start2,t_end1,t_end2)

    push!(n_maximaA, length(max_iA))
    push!(n_maximaB, length(max_iB))
    push!(n_minimaA, length(min_iA))
    push!(n_minimaB, length(min_iB))
end
deleteat!(n_minimaA, [1,4,5])
n_maximaA
n_maximaB
n_minimaA
n_minimaB
mean(n_maximaA)
std(n_maximaA)
maximum(n_maximaA)
minimum(n_maximaA)
tilt_from_counts(n_maximaA, n_minimaA, n_maximaB, n_minimaB; B = 0.142)

# example x1c error
t = all_time_x1c[3]
VB = all_voltageB_x1c[3]
max_iB, min_iB, filteredB, max_thB, min_thB = peak_analysis(t, VB,15,35,0.0015,sample_freq; N_recent = 20, factor = 0.1)
plot_peak_ana_single_zoom(t, filteredB, max_iB, min_iB, max_thB, min_thB, 157.5, 158.8, -0.001,0.001)
plot_peak_ana(t, filteredA, filteredB, max_iA, min_iA, max_thA, min_thA, max_iB, min_iB, max_thB, min_thB)


# example y1b error
max_iB, min_iB, filteredB, max_thB, min_thB = peak_analysis(t, VB,15,35,0.0015,sample_freq; N_recent = 20, factor = 0.4)
plot_peak_ana_single_zoom(t, filteredB, max_iB, min_iB, max_thB, min_thB, 111, 117, -0.001,0.001)
plot_peak_ana(t, filteredA, filteredB, max_iA, min_iA, max_thA, min_thA, max_iB, min_iB, max_thB, min_thB)


n_maximaA = []; n_minimaA = []
n_maximaB = []; n_minimaB = []

# Plotting
plot_peak_ana(t, filteredA, filteredB, max_iA, min_iA, max_thA, min_thA, max_iB, min_iB, max_thB, min_thB)


# Zoom
t_start1 = 0.4
t_start2 = 0.6
plot_peak_ana_start(t, filteredA, filteredB, max_iA, min_iA, max_thA, min_thA, max_iB, min_iB, max_thB, min_thB,t_start1, t_start2)


t_start1 = 0.3
t_start2 = 0.6
t_end1 = 200.35
t_end2 = 200.65
plot_peak_ana_start_end(t, filteredA, filteredB, max_iA, min_iA, max_thA, min_thA, max_iB, min_iB, max_thB, min_thB,t_start1, t_start2,t_end1,t_end2)


### motor speed
dt = 100000*1e-9

t_maxA = max_iA * dt
t_minA = min_iA * dt
t_maxB = max_iB * dt
t_minB = min_iB * dt

N_Amax = collect(1:length(t_maxA))
N_Amin = collect(1:length(t_minA))
N_Bmax = collect(1:length(t_maxB))
N_Bmin = collect(1:length(t_minB))




# linear plot of maxima
lp = plot(ylabel = L"N_{peak}", xlabel = "time [s]", xlims = (0,1.05*maximum(t_maxA)),ylims = (0,1.05*maximum(N_Amax)))
plot!(lp, t_maxA,N_Amax, label = "Ch A Maxima")
plot!(lp, t_maxB,N_Bmax, label = "Ch B Maxima")

#minima against maxima

lmm = plot(ylabel = L"N_{peak}", xlabel = "time [s]", xlims = (0,1.05*maximum(t_maxA)),ylims = (0,1.05*maximum(N_Amax)))
plot!(lmm, t_maxA,N_Amax, label = "Ch A Maxima")
plot!(lmm, t_minA, N_Amin, label = "Ch A Minima")

# linear fit

param, s_param = linear_peak_fit(t_maxA)
a, b = param

# with residuals

t = all_time_x1c[2]
VA = all_voltageA_x1c[2]
VB = all_voltageB_x1c[2]
max_iA, min_iA, filteredA, max_thA, min_thA = peak_analysis(t, VA,15,35,0.002,sample_freq; N_recent = 20, factor = 0.3)
max_iB, min_iB, filteredB, max_thB, min_thB = peak_analysis(t, VB,15,35,0.0008,sample_freq; N_recent = 20, factor = 0.15)
t_maxA = max_iA * dt
t_minA = min_iA * dt
t_maxB = max_iB * dt
t_minB = min_iB * dt
N_Amax = collect(1:length(t_maxA))
N_Amin = collect(1:length(t_minA))
N_Bmax = collect(1:length(t_maxB))
N_Bmin = collect(1:length(t_minB))

linear_residuals_plot(t_maxA,N_Amax)

# comparison of both movements

function compared_residuals_plot(xA,yA,xB,yB)
    pA, spA = linear_peak_fit(xA)
    aA, bA = pA
    resA = yA .- (aA*xA.+bA)
    pB, spB = linear_peak_fit(xB)
    aB, bB = pB
    resBA = yB .- (aA*xB.+bA)

    
    pl = plot(ylabel = L"N_{A,peak}(t) - f_{A}(t)", xlabel = "time [s]", gridalpha = 0.5,xlims = (0,maximum(xA)), ylims = (1.1*minimum(vcat(resA,resBA)),1.1*maximum(vcat(resA,resBA))))
    plot!(pl, xA, resA, label = "Ch A Maxima", color = :royalblue)
    plot!(pl, xA, zeros(length(xA)), label = "linear fit A", linestyle =:dash, color = :darkblue)

    plot!(pl, xB, resBA, label = "Ch B Maxima", color = :firebrick)
    plot!(pl, xB, (aB - aA) * xB .+ (bB - bA) , label = "linear fit B", linestyle =:dash, color = :red)
    display(pl)
end

for i in (1:6)
    t = all_time_y3[i]
    VA = all_voltageA_y3[i]
    VB = all_voltageB_y3[i]
    max_iA, min_iA, filtmeredA, max_thA, min_thA = peak_analysis(t, VA,15,35,0.0025,sample_freq; N_recent = 20, factor = 0.4)
    max_iB, min_iB, filteredB, max_thB, min_thB = peak_analysis(t, VB,15,35,0.0008,sample_freq; N_recent = 20, factor = 0.4)

    t_maxA = max_iA * dt
    t_minA = min_iA * dt
    t_maxB = max_iB * dt
    t_minB = min_iB * dt

    N_Amax = collect(1:length(t_maxA))
    N_Amin = collect(1:length(t_minA))
    N_Bmax = collect(1:length(t_maxB))
    N_Bmin = collect(1:length(t_minB))

    #linear_residuals_plot(t_maxB,N_Bmax)
    compared_residuals_plot(t_maxA,N_Amax,t_maxB,N_Bmax)
end

for i in (1:4)
    t = all_time_y2m[i]
    VA = all_voltageA_y2m[i]
    VB = all_voltageB_y2m[i]
    max_iA, min_iA, filtmeredA, max_thA, min_thA = peak_analysis(t, VA,15,35,0.0025,sample_freq; N_recent = 20, factor = 0.4)
    max_iB, min_iB, filteredB, max_thB, min_thB = peak_analysis(t, VB,15,35,0.0008,sample_freq; N_recent = 20, factor = 0.4)

    t_maxA = max_iA * dt
    t_minA = min_iA * dt
    t_maxB = max_iB * dt
    t_minB = min_iB * dt

    N_Amax = collect(1:length(t_maxA))
    N_Amin = collect(1:length(t_minA))
    N_Bmax = collect(1:length(t_maxB))
    N_Bmin = collect(1:length(t_minB))

    #linear_residuals_plot(t_maxB,N_Bmax)
    compared_residuals_plot(t_maxA,N_Amax,t_maxB,N_Bmax)
end

# different slopes
function differences_a(xA,xB)    
    pA, spA = linear_peak_fit(xA)
    aA, bA = pA
    pB, spB = linear_peak_fit(xB)
    aB, bB = pB
    return aA - aB
end

differences_a(t_maxA,t_maxB)

# multiple measurements

Δa_max = []; Δa_min = []
for i in (1:length(all_time_x))

    t = all_time_x[i]
    VA = all_voltageA_x[i]
    VB = all_voltageB_x[i]

    max_iA, min_iA, filteredA, max_thA, min_thA = peak_analysis(t, VA,15,35,0.002,sample_freq; N_recent = 20, factor = 0.3)
    max_iB, min_iB, filteredB, max_thB, min_thB = peak_analysis(t, VB,15,35,0.002,sample_freq; N_recent = 20, factor = 0.4)

    t_maxA = max_iA * dt
    t_minA = min_iA * dt
    t_maxB = max_iB * dt
    t_minB = min_iB * dt

    diff_a_max = differences_a(t_maxA, t_maxB)
    diff_a_min = differences_a(t_minA, t_minB)
    push!(Δa_max, diff_a_max)
    push!(Δa_min, diff_a_min)
end
