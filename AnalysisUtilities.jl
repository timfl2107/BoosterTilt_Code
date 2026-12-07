using Plots
using Statistics
using DSP
using LsqFit
using LaTeXStrings


function BoosterMovement(Maxima, Minima)
    peaks = vcat(maxima, minima)
    p_mean = mean(peaks)
    p_std = std(peaks)
    return p_mean, p_std
end

function ExpecMovement(steps; one_step = 1250, λ = 532)
    return steps * one_step / (λ / 2)
end
a = ExpecMovement(1000)
 1 - 4686/ a
function bandpass(t::Vector{Float64},V::Vector{Float64},LowerLimit,UpperLimit,Threshold, SampleFreq)
    fn = SampleFreq/2
    peak_threshold   = Threshold
    minima_threshold = -Threshold

    hp = digitalfilter(Highpass(0.5/fn), Butterworth(2))  # adjust 0.5 Hz to taste
    V_hp = filtfilt(hp, V)

    bp = digitalfilter(
        Bandpass(LowerLimit/fn, UpperLimit/fn),
        Butterworth(4)
    )

    filtered = filtfilt(bp, V_hp)

    peak_indices = Int[]
    for k in 2:length(filtered)-1

        if filtered[k] > peak_threshold &&
        filtered[k] > filtered[k-1] &&
        filtered[k] > filtered[k+1]

            push!(peak_indices, k)
        end
    end

    minima_indices = Int[]
    for k in 2:length(filtered)-1

        if filtered[k] < minima_threshold &&
        filtered[k] < filtered[k-1] &&
        filtered[k] < filtered[k+1]

            push!(minima_indices, k)
        end
    end

    println("Number of maxima: ", length(peak_indices))
    println("Number of minima: ", length(minima_indices))

    p = plot(t, filtered,
    label="filtered signal",
    xlabel="time (s)",
    ylabel="voltage"
    )

    scatter!(p,
        t[peak_indices],
        filtered[peak_indices],
        label="maxima"
    )

    scatter!(p,
        t[minima_indices],
        filtered[minima_indices],
        label="minima"
    )
    hline!(p,[peak_threshold], label = "boundary", color = "black")
    hline!(p,[minima_threshold], label = "", color = "black")
    display(p)
    return length(peak_indices), length(minima_indices)
end


function bandpass_advanced(t::Vector{Float64}, V::Vector{Float64}, LowerLimit, UpperLimit, 
                           first_threshold, SampleFreq; N_recent = 50, factor = 0.3, Plot = true)
    fn = SampleFreq/2
    first_min = -first_threshold

    bp = digitalfilter(
        Bandpass(LowerLimit/fn, UpperLimit/fn),
        Butterworth(4)
    )
    filtered = filtfilt(bp, V)

    # ignore first 0.3 seconds
    t_start = searchsortedfirst(t, t[1] + 0.3)

    # adaptive peak threshold
    peak_thresholds = [first_threshold]
    peak_threshold  = [first_threshold]
    peak_indices    = Int[]

    for k in t_start:length(filtered)-1
        if filtered[k] > peak_threshold[end] &&
           filtered[k] > filtered[k-1] &&
           filtered[k] > filtered[k+1]

            push!(peak_thresholds, filtered[k])
            recent = peak_thresholds[max(1, end-N_recent+1):end]
            push!(peak_threshold, factor * mean(recent))
            push!(peak_indices, k)
        end
    end

    # adaptive minima threshold
    minima_thresholds = [first_min]
    minima_threshold  = [first_min]
    minima_indices    = Int[]

    for k in t_start:length(filtered)-1
        if filtered[k] < minima_threshold[end] &&
           filtered[k] < filtered[k-1] &&
           filtered[k] < filtered[k+1]

            push!(minima_thresholds, filtered[k])
            recent = minima_thresholds[max(1, end-N_recent+1):end]
            push!(minima_threshold, factor * mean(recent))  # factor of negative values → stays negative
            push!(minima_indices, k)
        end
    end

    println("Number of maxima: ", length(peak_indices))
    println("Number of minima: ", length(minima_indices))

    p = plot(
        label="filtered signal",
        xlabel="time (s)",
        ylabel="voltage"
    )

    if Plot == true
        plot!(p, t, filtered)
    end
    scatter!(p, t[peak_indices],   filtered[peak_indices],   label="maxima")
    scatter!(p, t[minima_indices], filtered[minima_indices], label="minima")

    plot!(p, t[peak_indices],   peak_threshold[2:end],   color="black", label="adaptive max threshold")
    plot!(p, t[minima_indices], minima_threshold[2:end], color="red",   label="adaptive min threshold")

    display(p)
    return length(peak_indices), length(minima_indices)
end

function bandpass_advanced_times(t::Vector{Float64}, V::Vector{Float64}, LowerLimit, UpperLimit, 
                           first_threshold, SampleFreq; N_recent = 50, factor = 0.3, Plot = true)
    fn = SampleFreq/2
    first_min = -first_threshold

    bp = digitalfilter(
        Bandpass(LowerLimit/fn, UpperLimit/fn),
        Butterworth(4)
    )
    filtered = filtfilt(bp, V)

    # ignore first 0.3 seconds
    t_start = searchsortedfirst(t, t[1] + 0.3)

    # adaptive peak threshold
    peak_thresholds = [first_threshold]
    peak_threshold  = [first_threshold]
    peak_indices    = Int[]

    for k in t_start:length(filtered)-1
        if filtered[k] > peak_threshold[end] &&
           filtered[k] > filtered[k-1] &&
           filtered[k] > filtered[k+1]

            push!(peak_thresholds, filtered[k])
            recent = peak_thresholds[max(1, end-N_recent+1):end]
            push!(peak_threshold, factor * mean(recent))
            push!(peak_indices, k)
        end
    end

    # adaptive minima threshold
    minima_thresholds = [first_min]
    minima_threshold  = [first_min]
    minima_indices    = Int[]

    for k in t_start:length(filtered)-1
        if filtered[k] < minima_threshold[end] &&
           filtered[k] < filtered[k-1] &&
           filtered[k] < filtered[k+1]

            push!(minima_thresholds, filtered[k])
            recent = minima_thresholds[max(1, end-N_recent+1):end]
            push!(minima_threshold, factor * mean(recent))  # factor of negative values → stays negative
            push!(minima_indices, k)
        end
    end

    println("Number of maxima: ", length(peak_indices))
    println("Number of minima: ", length(minima_indices))

    p = plot(
        label="filtered signal",
        xlabel="time (s)",
        ylabel="voltage"
    )

    if Plot == true
        plot!(p, t, filtered)
    end
    scatter!(p, t[peak_indices],   filtered[peak_indices],   label="maxima")
    scatter!(p, t[minima_indices], filtered[minima_indices], label="minima")

    plot!(p, t[peak_indices],   peak_threshold[2:end],   color="black", label="adaptive max threshold")
    plot!(p, t[minima_indices], minima_threshold[2:end], color="red",   label="adaptive min threshold")

    display(p)
    return length(peak_indices), length(minima_indices), peak_indices, minima_indices
end


function angle_calc(vectorA, vectorB; d = 125, λ = 532 * 1e-6)
    meanA = mean(vectorA)
    meanB = mean(vectorB)
    l = mean([meanA, meanB])
    movement = l/2 * λ
    differences = vectorA .- vectorB
    diff = mean(differences)
    ds = diff * λ
    theta = rad2deg(ds / (2*d))
    thetapermm = theta / movement
    deviation = diff/l
    println("θ = ", round(theta, digits = 6))
    println("θ / mm = ", round(thetapermm, digits = 6))
    println("deviation in % = ", round(deviation*100, digits = 6))
    return theta, thetapermm, deviation
end

using Statistics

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

function tilt_from_counts(n_a::AbstractVector, n_b::AbstractVector;
                          λ = 532e-9, B = 0.125, ΔB = 0.005, σ_sys = 1.0)
    length(n_a) == length(n_b) || error("n_a and n_b must have the same length")
    n = length(n_a)
    n > 1 || error("At least 2 measurements are needed for the statistical uncertainty")

    # difference per measurement (correlations of A and B are contained in the spread of D)
    D = n_b .- n_a
    D̄ = mean(D)

    # statistical uncertainty: standard error of the mean of D
    σ_stat = std(D) / sqrt(n)

    # systematic uncertainty: σ_sys per channel, independent -> sqrt(2) * σ_sys
    σ_sys_D = sqrt(2) * σ_sys

    # total uncertainty of the difference
    ΔD = sqrt(σ_stat^2 + σ_sys_D^2)

    # tilt: θ = D̄ * λ / (2B)
    k = λ / (2B)                      # rad per fringe
    θ = D̄ * k
    Δθ = sqrt((k * ΔD)^2 + (θ * ΔB / B)^2)   # propagation of ΔD and ΔB

    rad2deg4 = 180 / π * 1e4          # rad -> 1e-4 deg

    return (n = n,
            D = D̄,  ΔD = ΔD,  σ_stat = σ_stat,  σ_sys = σ_sys_D,
            θ_rad = θ,  Δθ_rad = Δθ,
            θ_deg4 = θ * rad2deg4,  Δθ_deg4 = Δθ * rad2deg4)   # in 1e-4 deg
end

# Convenience: directly from the max/min columns of the table
tilt_from_counts(a_max, a_min, b_max, b_min; kwargs...) =
    tilt_from_counts((a_max .+ a_min) ./ 2, (b_max .+ b_min) ./ 2; kwargs...)

function plot_rawAB(t,VA,VB)
    p1 = plot(
        t, VA,
        ylabel = "Voltage [V]",
        label = "Channel A",
        color = :royalblue,
        linewidth = 1.5,
        legend = :topright,
        xlims = (minimum(t), maximum(t))
    )

    p2 = plot(
        t, VB,
        xlabel = "Time [s]",
        ylabel = "Voltage [V]",
        label = "Channel B",
        color = :firebrick,
        linewidth = 1.5,
        legend = :topright,
        xlims = (minimum(t), maximum(t))
    )

    p_ges = plot(p1, p2, layout = (2,1), link = :x, size = (900, 620))
    display(p_ges)
    return
end

function plot_rawAB_low(t,VA,VB)
    p1 = plot(
        t[1:20:end], VA[1:20:end],
        ylabel = "Voltage [V]",
        label = "Channel A",
        color = :royalblue,
        linewidth = 1.5,
        legend = :topright,
        xlims = (minimum(t), maximum(t))
    )

    p2 = plot(
        t[1:20:end], VB[1:20:end],
        xlabel = "Time [s]",
        ylabel = "Voltage [V]",
        label = "Channel B",
        color = :firebrick,
        linewidth = 1.5,
        legend = :topright,
        xlims = (minimum(t), maximum(t))
    )

    p_ges = plot(p1, p2, layout = (2,1), link = :x, size = (900, 620))
    display(p_ges)
    return
end


function bandpass_filter(V::Vector{Float64},LowerLimit,UpperLimit, SampleFreq)
    fn = SampleFreq/2

    bp = digitalfilter(
        Bandpass(LowerLimit/fn, UpperLimit/fn),
        Butterworth(4)
    )

    filtered = filtfilt(bp, V)
    
    return filtered
end

function peak_analysis(t::Vector{Float64}, V::Vector{Float64}, LowerLimit, UpperLimit, 
                           first_threshold, SampleFreq; N_recent = 50, factor = 0.3)
    
    first_min = -first_threshold

    filtered = bandpass_filter(V, LowerLimit, UpperLimit, SampleFreq)

    # ignore first 0.3 seconds
    t_start = searchsortedfirst(t, t[1] + 0.3)

    # adaptive peak threshold
    peak_thresholds = [first_threshold]
    peak_threshold  = [first_threshold]
    peak_indices    = Int[]

    for k in t_start:length(filtered)-1
        if filtered[k] > peak_threshold[end] &&
           filtered[k] > filtered[k-1] &&
           filtered[k] > filtered[k+1]

            push!(peak_thresholds, filtered[k])
            recent = peak_thresholds[max(1, end-N_recent+1):end]
            push!(peak_threshold, factor * mean(recent))
            push!(peak_indices, k)
        end
    end

    # adaptive minima threshold
    minima_thresholds = [first_min]
    minima_threshold  = [first_min]
    minima_indices    = Int[]

    for k in t_start:length(filtered)-1
        if filtered[k] < minima_threshold[end] &&
           filtered[k] < filtered[k-1] &&
           filtered[k] < filtered[k+1]

            push!(minima_thresholds, filtered[k])
            recent = minima_thresholds[max(1, end-N_recent+1):end]
            push!(minima_threshold, factor * mean(recent))  # factor of negative values → stays negative
            push!(minima_indices, k)
        end
    end

    println("Number of maxima: ", length(peak_indices))
    println("Number of minima: ", length(minima_indices))

    return peak_indices, minima_indices, filtered, peak_threshold[2:end], minima_threshold[2:end]
end

function plot_peak_ana(t, VA_bp, VB_bp, max_iA, min_iA, max_thA, min_thA, max_iB, min_iB, max_thB, min_thB)
    p1 = plot(t, VA_bp,
        label="Ch A filtered",
        xlabel="Time [s]",
        ylabel="Voltage [V]"
    )

    scatter!(p1, t[max_iA],   VA_bp[max_iA],   label="maxima",  markersize = 3, markerstrokewidth = 0.5)
    scatter!(p1, t[min_iA], VA_bp[min_iA], label="minima", markersize = 3, markerstrokewidth = 0.5)

    plot!(p1, t[max_iA], max_thA,   color="black", label="adaptive max threshold")
    plot!(p1, t[min_iA], min_thA, color="red",   label="adaptive min threshold")

    p2 = plot(t, VB_bp,
        label="Ch B filtered",
        xlabel="Time [s]",
        ylabel="Voltage [V]"
    )
    scatter!(p2, t[max_iB],   VB_bp[max_iB],   label="maxima",  markersize = 3, markerstrokewidth = 0.5)
    scatter!(p2, t[min_iB], VB_bp[min_iB], label="minima",  markersize = 3, markerstrokewidth = 0.5)

    plot!(p2, t[max_iB], max_thB,   color="black", label="adaptive max threshold")
    plot!(p2, t[min_iB], min_thB, color="red",   label="adaptive min threshold")

    p = plot(p1,p2, layout = (2,1), link = :x, size = (900, 620), left_margin = 3Plots.mm)
    display(p)
end

function plot_peak_ana_single_zoom(t, V, max_i, min_i, max_th, min_th, x_left, x_right, y_b, y_top)
    p1 = plot(t, V,
        label="Ch B filtered",
        xlabel="Time [s]",
        ylabel="Voltage [V]"
    )

    scatter!(p1, t[max_i],   V[max_i],   label="maxima",  markersize = 3, markerstrokewidth = 0.5)
    scatter!(p1, t[min_i], V[min_i], label="minima", markersize = 3, markerstrokewidth = 0.5)

    plot!(p1, t[max_i], max_th,   color="black", label="adaptive max threshold")
    plot!(p1, t[min_i], min_th, color="red",   label="adaptive min threshold")
    plot!(p1, xlims = (x_left, x_right), ylims = (y_b, y_top))
    display(p1)
end

function plot_peak_ana_start(t, VA_bp, VB_bp, max_iA, min_iA, max_thA, min_thA, max_iB, min_iB, max_thB, min_thB, t_start1, t_start2)
    dt = 100000*1e-9
    start1 = round(Int,t_start1/dt);start2 = round(Int,t_start2/dt)
    #t = t[start1:start2]; VA_bp = VA_bp[start1:start2] ; VB_bp = VB_bp[start1:start2]
    p1 = plot(t, VA_bp,
        label="Ch A filtered",
        xlabel="Time [s]",
        ylabel="Voltage [V]",
        xlims = (0.95*t[start1], 1.05*t[start2]),
        ylims = (1.1* minimum(VA_bp[start1:start2]), 1.1 * maximum(VA_bp[start1:start2]))
    )

    scatter!(p1, t[max_iA],   VA_bp[max_iA],   label="maxima",  markersize = 3, markerstrokewidth = 0.5)
    scatter!(p1, t[min_iA], VA_bp[min_iA], label="minima", markersize = 3, markerstrokewidth = 0.5)

    plot!(p1, t[max_iA], max_thA,   color="black", label="adaptive max threshold")
    plot!(p1, t[min_iA], min_thA, color="red",   label="adaptive min threshold")

    p2 = plot(t, VB_bp,
        label="Ch B filtered",
        xlabel="Time [s]",
        ylabel="Voltage [V]",
        xlims = (0.95*t[start1], 1.05*t[start2])
    )
    scatter!(p2, t[max_iB],   VB_bp[max_iB],   label="maxima",  markersize = 3, markerstrokewidth = 0.5)
    scatter!(p2, t[min_iB], VB_bp[min_iB], label="minima",  markersize = 3, markerstrokewidth = 0.5)

    plot!(p2, t[max_iB], max_thB,   color="black", label="adaptive max threshold")
    plot!(p2, t[min_iB], min_thB, color="red",   label="adaptive min threshold")

    p = plot(p1,p2, layout = (2,1), link = :x, size = (900, 620))
    display(p)
    return
end


function plot_peak_ana_start_end(t, VA_bp, VB_bp,
                                  max_iA, min_iA, max_thA, min_thA,
                                  max_iB, min_iB, max_thB, min_thB,
                                  t_start1, t_start2, t_end1, t_end2)

    # --- locate windows directly from time values, O(log n), no dt/uniformity assumption ---
    i_s1, i_s2 = searchsortedfirst(t, t_start1), searchsortedfirst(t, t_start2)
    i_e1, i_e2 = searchsortedfirst(t, t_end1),   searchsortedfirst(t, t_end2)

    # max_iA/min_iA are built in increasing order in peak_analysis, so they're sorted
    # -> slicing with searchsortedfirst/last is O(log n) instead of filtering the whole array
    window(idxs, th, lo, hi) = begin
        a = searchsortedfirst(idxs, lo)
        b = searchsortedlast(idxs, hi)
        a2 = a > 1 ? a - 1 : a          # grab one point before, if it exists
        b2 = b < length(idxs) ? b + 1 : b  # grab one point after, if it exists
        b2 < a2 ? (Int[], Float64[]) : (idxs[a2:b2], th[a2:b2])
    end

    max_iA_s, max_thA_s = window(max_iA, max_thA, i_s1, i_s2)
    min_iA_s, min_thA_s = window(min_iA, min_thA, i_s1, i_s2)
    max_iA_e, max_thA_e = window(max_iA, max_thA, i_e1, i_e2)
    min_iA_e, min_thA_e = window(min_iA, min_thA, i_e1, i_e2)

    max_iB_s, max_thB_s = window(max_iB, max_thB, i_s1, i_s2)
    min_iB_s, min_thB_s = window(min_iB, min_thB, i_s1, i_s2)
    max_iB_e, max_thB_e = window(max_iB, max_thB, i_e1, i_e2)
    min_iB_e, min_thB_e = window(min_iB, min_thB, i_e1, i_e2)

    @views begin
        # shared y-limits per channel, computed once over both windows together
        yA_lo = 1.1 * min(minimum(VA_bp[i_s1:i_s2]), minimum(VA_bp[i_e1:i_e2]))
        yA_hi = 1.1 * max(maximum(VA_bp[i_s1:i_s2]), maximum(VA_bp[i_e1:i_e2]))
        yB_lo = 1.1 * min(minimum(VB_bp[i_s1:i_s2]), minimum(VB_bp[i_e1:i_e2]))
        yB_hi = 1.1 * max(maximum(VB_bp[i_s1:i_s2]), maximum(VB_bp[i_e1:i_e2]))

        mstyle = (markersize = 3, markerstrokewidth = 0.5)

        # ----- Channel A : start -----
        pA1 = plot(t[i_s1:i_s2], VA_bp[i_s1:i_s2];
            ylabel = "Voltage [V]", label = "Ch A filtered",
            xlims = (t[i_s1], t[i_s2]), ylims = (yA_lo, yA_hi), gridalpha = 0.5, legend = :bottomleft, legendfontsize = 7)
        scatter!(pA1, t[max_iA_s], VA_bp[max_iA_s]; label = "maxima", mstyle...)
        scatter!(pA1, t[min_iA_s], VA_bp[min_iA_s]; label = "minima", mstyle...)
        plot!(pA1, t[max_iA_s], max_thA_s; color = :black, label = "adaptive max threshold")
        plot!(pA1, t[min_iA_s], min_thA_s; color = :red,   label = "adaptive min threshold")
        vline!(pA1, [t[i_s2]]; color = :black, linewidth = 2, label = "")

        # ----- Channel A : end -----
        pA2 = plot(t[i_e1:i_e2], VA_bp[i_e1:i_e2];
            label = "", xlims = (t[i_e1], t[i_e2]), ylims = (yA_lo, yA_hi),
            yaxis = false, gridalpha = 0.5)
        scatter!(pA2, t[max_iA_e], VA_bp[max_iA_e]; label = "", mstyle...)
        scatter!(pA2, t[min_iA_e], VA_bp[min_iA_e]; label = "", mstyle...)
        plot!(pA2, t[max_iA_e], max_thA_e; color = :black, label = "")
        plot!(pA2, t[min_iA_e], min_thA_e; color = :red,   label = "")
        vline!(pA2, [t[i_e1]]; color = :black, linewidth = 2, label = "")

        # ----- Channel B : start -----
        pB1 = plot(t[i_s1:i_s2], VB_bp[i_s1:i_s2];
            xlabel = "Time [s]", ylabel = "Voltage [V]", label = "Ch B filtered",
            xlims = (t[i_s1], t[i_s2]), ylims = (yB_lo, yB_hi), gridalpha = 0.5, legend = :bottomleft, legendfontsize = 7, left_margin = 6Plots.mm)
        scatter!(pB1, t[max_iB_s], VB_bp[max_iB_s]; label = "maxima", mstyle...)
        scatter!(pB1, t[min_iB_s], VB_bp[min_iB_s]; label = "minima", mstyle...)
        plot!(pB1, t[max_iB_s], max_thB_s; color = :black, label = "adaptive max threshold")
        plot!(pB1, t[min_iB_s], min_thB_s; color = :red,   label = "adaptive min threshold")
        vline!(pB1, [t[i_s2]]; color = :black, linewidth = 2, label = "")

        # ----- Channel B : end -----
        pB2 = plot(t[i_e1:i_e2], VB_bp[i_e1:i_e2];
            xlabel = "Time [s]", label = "",
            xlims = (t[i_e1], t[i_e2]), ylims = (yB_lo, yB_hi),
            yaxis = false, gridalpha = 0.5)
        scatter!(pB2, t[max_iB_e], VB_bp[max_iB_e]; label = "", mstyle...)
        scatter!(pB2, t[min_iB_e], VB_bp[min_iB_e]; label = "", mstyle...)
        plot!(pB2, t[max_iB_e], max_thB_e; color = :black, label = "")
        plot!(pB2, t[min_iB_e], min_thB_e; color = :red,   label = "")
        vline!(pB2, [t[i_e1]]; color = :black, linewidth = 2, label = "")
    end

    p = plot(pA1, pA2, pB1, pB2, layout = @layout([a b; c d]), size = (900, 620))
    display(p)
    return
end

function linear_peak_fit(x)
    y = collect(1:length(x))
    model(x, p) = p[1] .* x .+ p[2]

    fit = curve_fit(model, x, y, [20.0, 0.0])

    return fit.param, stderror(fit)
end

function linear_residuals_plot(x,y)
    p, sp = linear_peak_fit(x)
    a, b = p
    res = y .- (a*x.+b)
    pl1 =  plot(ylabel = L"N_{peak}", xlabel = "time [s]", xlims = (0,1.05*maximum(x)),ylims = (0,1.05*maximum(y)))
    plot!(pl1, x, y, label = "Ch A Maxima")
    #plot!(pl1, x, a .* x .+ b)

    pl2 = plot(ylabel = L"N_{peak}(t) - f(t)", xlabel = "time [s]", xlims = (0,maximum(x)), ylims = (-10,10))
    plot!(pl2, x, res, label = "Ch A Maxima")
    plot!(pl2, x, zeros(length(x)), label = "linear fit", linestyle =:dash)

    p = plot(pl1,pl2, layout = (2,1), size = (900, 620))
    display(p)
    return a,b
end
